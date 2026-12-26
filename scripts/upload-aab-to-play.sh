#!/usr/bin/env bash
# upload-aab-to-play.sh — push an already-built release AAB to a Google Play
# closed-testing track, with bilingual (en-GB + da-DK) release notes lifted
# straight from release.md.
#
# It drives the Google Play Developer API (Android Publisher v3 `edits`
# transaction — https://developers.google.com/android-publisher):
#
#   edits.insert → bundles.upload → tracks.update → edits.commit
#
# Release notes: the FIRST version block in release.md is the one being shipped.
# Its <en-GB>…</en-GB> and <da-DK>…</da-DK> bodies map 1:1 onto Play's `language`
# codes, so they go straight into the API's releaseNotes array (Play caps each
# locale at 500 characters — checked up front).
#
# Auth: a Google Cloud service account with the Android Publisher API enabled,
# invited under Play Console → Users & permissions with "Release to testing
# tracks" for this app. Its JSON key is a *publishing* credential (write access
# to the store listing) — NOT committed; it lives git-ignored at
# ./local_files/play-service-account.json (override with --key or $PLAY_SERVICE_ACCOUNT_JSON).
#
# Caveat: Play requires the VERY FIRST bundle for a new app to be uploaded by
# hand in the Console before the API will accept uploads. After that, this script
# handles every subsequent closed-testing release.
#
# ── This app publishes to CLOSED ALPHA, and nowhere else ─────────────────────
# The track is hard-pinned to "alpha". There is deliberately no --track flag:
# open testing and production are not destinations for this script, and a typo
# must not be able to make one.
#
# ── Why the track-precedence gate exists ─────────────────────────────────────
# Play serves a tester the build from the HIGHEST-PRIORITY track they belong to:
#
#     internal  →  closed (alpha)  →  open (beta)  →  production
#
# So a release left active on `internal` pins every tester who is also an
# internal tester to it, and a freshly published alpha build never reaches them.
# When the stale build's versionCode is *lower* than the new one, Play can
# neither update nor downgrade, so the Store simply offers nothing — which looks
# exactly like a broken package. The publish output stays green throughout,
# because every check verifies what was *uploaded* rather than what the store
# hands out. The sibling app lost hours to this three times.
#
# After committing, this script therefore re-reads the tracks and fails if
# `internal` holds an active release (exit 3), or if it cannot see the build on
# alpha (exit 4). Play has the bundle in both cases: never upload it again.
# Draft releases are ignored: a draft serves nobody, so an empty draft track
# must not trip the gate.
#
# Known blind spot: the API does NOT report whether a track is *paused* — a
# paused track still returns its last release with status "completed". The gate
# only ever fails on `internal`, so this cannot block a release, but do not read
# the audit's `beta`/`production` lines as proof that those tracks are live.
#
# Prereqs:
#   • A release AAB already built — run scripts/build-aab.sh first.
#   • jq, curl, openssl on PATH.
#
# Usage:
#   bash scripts/upload-aab-to-play.sh                     # publish to "alpha" (Closed testing), prompts before commit
#   bash scripts/upload-aab-to-play.sh --dry-run          # everything except commit (validates auth + upload + notes)
#   bash scripts/upload-aab-to-play.sh --audit-tracks     # read-only: print every track, run the precedence gate, upload nothing
#   bash scripts/upload-aab-to-play.sh --draft            # stage on alpha as a draft (review in Console before rollout)
#   bash scripts/upload-aab-to-play.sh --yes              # skip the confirmation prompt
#   bash scripts/upload-aab-to-play.sh --aab path/to.aab --key path/to/sa.json --notes release.md

set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/lib/common.sh

# ─── args ────────────────────────────────────────────────────────────────────
# The destination is CLOSED ALPHA and nothing else. Not a variable you pass in —
# there is no --track flag on purpose (see the header).
readonly track="alpha"

# Tracks Play ranks ABOVE our closed track. A tester who is also on one of these
# is served that build instead of ours, so an active release here silently
# starves closed testing. `beta` (open) and `production` rank *below* closed and
# cannot shadow us — they are reported by --audit-tracks but never fail the gate.
readonly outranking_tracks=(internal)

# Every track worth printing in an audit, highest priority first.
readonly all_tracks=(internal alpha beta production)

status="completed"       # completed = released to all testers; draft = staged for Console review
aab="build/app/outputs/bundle/release/app-release.aab"
aab_given=0
key="${PLAY_SERVICE_ACCOUNT_JSON:-local_files/play-service-account.json}"
notes_file="release.md"
package="dk.stormstyrken.twelvestepsapp"   # the Android applicationId (override with --package)
dry_run=0
assume_yes=0
audit_only=0
self_test=0
raw_tracks=0
test_build=0

while (( $# )); do
  case "$1" in
    --status)   shift; status="${1:?--status needs a value}" ;;
    --draft)    status="draft" ;;
    --aab)      shift; aab="${1:?--aab needs a path}"; aab_given=1 ;;
    --key)      shift; key="${1:?--key needs a path}" ;;
    --notes)    shift; notes_file="${1:?--notes needs a path}" ;;
    --package)  shift; package="${1:?--package needs a value}" ;;
    --dry-run)  dry_run=1 ;;
    --audit-tracks) audit_only=1 ;;
    --raw)          raw_tracks=1 ;;
    --self-test)    self_test=1 ;;
    --test-build)   test_build=1 ;;
    -y|--yes)   assume_yes=1 ;;
    -h|--help)  usage; exit 0 ;;
    --track)
      err "There is no --track flag: this app publishes to closed '$track' only."
      err "Open testing and production are not destinations for this script."
      exit 2 ;;
    *) err "unknown flag: $1"; exit 2 ;;
  esac
  shift
done

# --test-build is a build for testers that goes no further: no release, no gate.
[ "$((dry_run + audit_only + self_test + test_build))" -gt 0 ] || release_gate

# ─── the precedence gate (pure — no network, so --self-test can exercise it) ──
# A release only reaches testers when it is inProgress or completed. `draft`
# serves nobody and `halted` has been stopped, so neither may trip the gate — an
# empty draft track is exactly the false positive this must not produce.
active_releases_on() { # $1=tracks json, $2=track → "status versionCodes" lines
  jq -r --arg t "$2" '
    .tracks[]? | select(.track == $t) | .releases[]?
    | select(.status == "inProgress" or .status == "completed")
    | "\(.status) versionCode=\((.versionCodes // []) | join(","))"
  ' <<<"$1"
}

# Does [track] actually serve [versionCode] to testers right now? Exact list
# membership, not a substring match — "11" must not match versionCode 110.
track_serves_version() { # $1=tracks json, $2=track, $3=versionCode → count
  jq -r --arg t "$2" --arg vc "$3" '
    [ .tracks[]? | select(.track == $t) | .releases[]?
      | select(.status == "inProgress" or .status == "completed")
      | select(((.versionCodes // []) | map(tostring)) | index($vc))
    ] | length
  ' <<<"$1"
}

print_track_report() { # $1=tracks json → every release, active or not
  local t line found
  for t in "${all_tracks[@]}"; do
    found=0
    while IFS= read -r line; do
      [ -z "$line" ] && continue
      found=1
      printf '  %-12s %s\n' "$t" "$line"
    done < <(jq -r --arg t "$t" '
      .tracks[]? | select(.track == $t) | .releases[]?
      | "\(.status // "?")  versionCode=\((.versionCodes // []) | join(",") | if . == "" then "-" else . end)  \(.name // "")"
    ' <<<"$1")
    # A plain `[ … ] && printf` would leave the function's exit status at 1
    # whenever the last track *did* have a release, and `set -e` then kills the
    # script before the gate below ever runs.
    if [ "$found" -eq 0 ]; then
      printf '  %-12s %s\n' "$t" "(no releases)"
    fi
  done
  return 0
}

# Fails when a track Play ranks above ours holds a release testers would be
# served instead of the closed build. Returns 1 rather than exiting, so the
# caller can report a completed publish before the delivery verdict.
assert_no_outranking_release() { # $1=tracks json
  local t releases line bad=0
  for t in "${outranking_tracks[@]}"; do
    releases=$(active_releases_on "$1" "$t")
    if [ -n "$releases" ]; then
      bad=1
      err "Track '$t' outranks '$track' and holds an active release:"
      while IFS= read -r line; do
        [ -n "$line" ] && err "    $line"
      done <<<"$releases"
    fi
  done
  if [ "$bad" -eq 1 ]; then
    err ""
    err "Play serves each tester the highest-priority track they belong to, so"
    err "anyone on '${outranking_tracks[*]}' is offered that build instead of the one"
    err "just published to '$track' — and if its versionCode is lower, Play can"
    err "neither update nor downgrade, so the Store offers nothing at all."
    err "Halt or remove that release in Play Console → Testing, then re-run."
    return 1
  fi
  return 0
}

# Reading tracks needs an edit, and a committed edit can no longer be read — so
# the post-commit check opens a fresh throwaway edit and discards it. A failed
# read returns 1: an empty answer would look like "nothing outranks alpha".
read_tracks_json() { # → the tracks resource, via a short-lived edit
  local eid body failed=0
  eid=$(http POST "$api/edits" | jq -r .id) || return 1
  body=$(http GET "$api/edits/$eid/tracks") || failed=1
  # An edit that is not discarded expires by itself.
  (http DELETE "$api/edits/$eid" >/dev/null) || true
  [ "$failed" -eq 0 ] || return 1
  if ! jq -e '.tracks | type == "array"' >/dev/null 2>&1 <<<"$body"; then
    err "Play's answer holds no list of tracks."
    return 1
  fi
  printf '%s' "$body"
}

# ─── --self-test: prove the gate's query before trusting it ──────────────────
# The live tracks only ever exercise one branch (whatever they happen to hold),
# so the cases that matter — a draft-only track, a halted release, an absent
# track — are pinned here against the real functions above.
if [ "$self_test" -eq 1 ]; then
  header "Gate self-test"
  fails=0
  expect() { # $1=label $2=expected(pass|trip) $3=tracks json
    local out verdict
    out=$(assert_no_outranking_release "$3" 2>/dev/null) && verdict=pass || verdict=trip
    if [ "$verdict" = "$2" ]; then ok "$1 → $verdict"; else err "$1 → $verdict (expected $2)"; fails=$((fails+1)); fi
  }
  expect "internal holds only a draft"      pass '{"tracks":[{"track":"internal","releases":[{"status":"draft","versionCodes":["99"]}]}]}'
  expect "internal release halted"          pass '{"tracks":[{"track":"internal","releases":[{"status":"halted","versionCodes":["99"]}]}]}'
  expect "internal track absent"            pass '{"tracks":[{"track":"alpha","releases":[{"status":"completed","versionCodes":["110"]}]}]}'
  expect "no tracks at all"                 pass '{"tracks":[]}'
  expect "internal completed"               trip '{"tracks":[{"track":"internal","releases":[{"status":"completed","versionCodes":["99"]}]}]}'
  expect "internal inProgress"              trip '{"tracks":[{"track":"internal","releases":[{"status":"inProgress","versionCodes":["101"]}]}]}'
  expect "internal draft AND completed"     trip '{"tracks":[{"track":"internal","releases":[{"status":"draft","versionCodes":["120"]},{"status":"completed","versionCodes":["99"]}]}]}'
  # Lower-priority tracks cannot shadow a closed release — they must never trip.
  expect "beta + production active"         pass '{"tracks":[{"track":"beta","releases":[{"status":"completed","versionCodes":["98"]}]},{"track":"production","releases":[{"status":"completed","versionCodes":["106"]}]}]}'

  # The post-commit read-back: does alpha actually serve what we just pushed?
  expect_served() { # $1=label $2=expected count $3=versionCode $4=tracks json
    local got
    got=$(track_serves_version "$4" "$track" "$3")
    if [ "$got" = "$2" ]; then ok "$1 → $got"; else err "$1 → $got (expected $2)"; fails=$((fails+1)); fi
  }
  alpha110='{"tracks":[{"track":"alpha","releases":[{"status":"completed","versionCodes":["110"]}]}]}'
  expect_served "alpha serves 110"          1 110 "$alpha110"
  expect_served "110 is not matched by 11"  0 11  "$alpha110"
  expect_served "alpha does not serve 109"  0 109 "$alpha110"
  expect_served "a draft release counts as unserved" 0 110 \
    '{"tracks":[{"track":"alpha","releases":[{"status":"draft","versionCodes":["110"]}]}]}'
  expect_served "numeric versionCodes match too" 1 110 \
    '{"tracks":[{"track":"alpha","releases":[{"status":"completed","versionCodes":[110]}]}]}'

  # A read that failed is no answer: it must never reach the gate as "no releases".
  api="" tracks_answer=""
  http() { # stands in for Play; an empty answer is a failed request
    case "$1" in
      POST) printf '{"id":"e1"}' ;;
      GET)  [ -n "$tracks_answer" ] || exit 1; printf '%s' "$tracks_answer" ;;
    esac
  }
  expect_read() { # $1=label $2=expected(read|refused) $3=answer
    local verdict
    tracks_answer="$3"
    read_tracks_json >/dev/null 2>&1 && verdict=read || verdict=refused
    if [ "$verdict" = "$2" ]; then ok "$1 → $verdict"; else err "$1 → $verdict (expected $2)"; fails=$((fails+1)); fi
  }
  expect_read "tracks that were read"       read    "$alpha110"
  expect_read "the read failed"             refused ''
  expect_read "an answer without tracks"    refused '{}'

  # Notes come from the top version block, never from an older one.
  notes=$'2.0.0 - 2026-01-02:\n<en-GB>\nnew\n</en-GB>\n\n1.0.0 - 2026-01-01:\n<en-GB>\nold\n</en-GB>\n<da-DK>\ngammel\n</da-DK>'
  expect_notes() { # $1=label $2=tag $3=expected
    local got
    got=$(notes_block /dev/stdin "$2" <<<"$notes")
    if [ "$got" = "$3" ]; then ok "$1"; else err "$1: got '$got'"; fails=$((fails+1)); fi
  }
  expect_notes "notes come from the top block"           en-GB new
  expect_notes "a language it lacks is not taken below"  da-DK ''
  echo
  if [ "$fails" -eq 0 ]; then ok "gate self-test passed"; exit 0; fi
  err "$fails self-test case(s) failed"; exit 1
fi

# ─── pre-flight ──────────────────────────────────────────────────────────────
header "Pre-flight"

for tool in jq curl openssl; do
  command -v "$tool" >/dev/null 2>&1 || { err "$tool not on PATH — required."; exit 1; }
done
ok "jq / curl / openssl present"

if [ "$audit_only" -eq 0 ]; then
  if [ ! -f "$aab" ]; then
    err "AAB not found: $aab"
    err "Build one first: bash scripts/build-aab.sh"
    exit 1
  fi
  aab_abs=$(realpath "$aab")
  size_mb=$(( $(stat -c%s "$aab_abs" 2>/dev/null || stat -f%z "$aab_abs") / 1024 / 1024 ))
  ok "AAB: $aab_abs (${size_mb} MB)"
else
  ok "Audit only — no AAB needed, nothing will be uploaded"
fi

if [ ! -f "$key" ]; then
  err "Service-account key not found: $key"
  err "Create one (Google Cloud → service account → enable Android Publisher API),"
  err "invite its email under Play Console → Users & permissions with 'Release to"
  err "testing tracks', download the JSON key to ./local_files/play-service-account.json"
  err "(git-ignored), or pass --key / set \$PLAY_SERVICE_ACCOUNT_JSON."
  exit 1
fi
if ! jq -e '.client_email and .private_key' "$key" >/dev/null 2>&1; then
  err "$key is not a valid service-account JSON (missing client_email / private_key)."
  exit 1
fi
ok "Service-account key: $key ($(jq -r .client_email "$key"))"
ok "Play package: $package"

# ─── parse release notes (FIRST block in release.md = the release being shipped) ─
if [ "$audit_only" -eq 0 ]; then
header "Release notes"

read_play_notes "$notes_file"
ok "v$version — en-GB ${len_en} chars, da-DK ${len_da} chars (≤ 500)"
fi

play_sign_in "$key" "$package"

# ─── audit-only mode: report every track, run the gate, upload nothing ───────
if [ "$audit_only" -eq 1 ]; then
  header "Track audit"
  tracks_json=$(read_tracks_json) || {
    err "The tracks could not be read, so nothing is known about them. Run it again."
    exit 1
  }
  if [ "$raw_tracks" -eq 1 ]; then
    jq . <<<"$tracks_json"
    echo
  fi
  print_track_report "$tracks_json"
  echo

  # Exercise the same read-back the post-commit step uses, against the build
  # SSOT, so the audit reports what the store hands out — not just what exists.
  want_code=$(pubspec_build)
  if [ "$(track_serves_version "$tracks_json" "$track" "$want_code")" -gt 0 ]; then
    ok "'$track' serves versionCode $want_code (pubspec.yaml's current build)."
  else
    warn "'$track' does not serve versionCode $want_code — pubspec.yaml is ahead of the store."
  fi

  if assert_no_outranking_release "$tracks_json"; then
    ok "No track outranking '$track' holds an active release."
    echo
    warn "The Android Publisher API does not expose whether a track is PAUSED:"
    warn "a paused track still reports its last release as 'completed'. The"
    warn "'beta' and 'production' lines above are informational only — confirm"
    warn "their real state in Play Console before acting on them."
    exit 0
  fi
  exit 3
fi

# ─── 1. open an edit ─────────────────────────────────────────────────────────
header "Open edit"
edit_id=$(http POST "$api/edits" | jq -r .id)
ok "Edit $edit_id"

# ─── 2. upload the bundle ────────────────────────────────────────────────────
header "Upload bundle"
say "uploading ${size_mb} MB…"
upload_resp=$(http POST "$upload_api/edits/$edit_id/bundles?uploadType=media" \
  -H "Content-Type: application/octet-stream" --data-binary "@$aab_abs")
version_code=$(jq -r .versionCode <<<"$upload_resp")
[ -n "$version_code" ] && [ "$version_code" != "null" ] || { err "Upload returned no versionCode."; exit 1; }
ok "Uploaded — versionCode $version_code"

# An old bundle left in the build folder would go out with the new notes.
want_code=$(pubspec_build)
if [ "$version_code" != "$want_code" ]; then
  if [ "$aab_given" -eq 0 ]; then
    err "The bundle is build $version_code, but pubspec.yaml names $want_code: it is an old build."
    err "Nothing was published. Build it again: bash scripts/build-aab.sh"
    http DELETE "$api/edits/$edit_id" >/dev/null
    exit 1
  fi
  warn "The bundle is build $version_code, pubspec.yaml names $want_code — going on, because --aab names it."
fi

# ─── 2b. attach the R8 mapping file ──────────────────────────────────────────
# Without it Play flags the bundle ("no deobfuscation file") and shows
# obfuscated crash / ANR traces. Produced by isMinifyEnabled in
# android/app/build.gradle.kts next to the bundle.
mapping="${aab_abs%/bundle/release/*}/mapping/release/mapping.txt"
if [ -f "$mapping" ]; then
  say "uploading R8 mapping ($(du -h "$mapping" | cut -f1 | tr -d ' '))…"
  http POST "$upload_api/edits/$edit_id/apks/$version_code/deobfuscationFiles/proguard?uploadType=media" \
    -H "Content-Type: application/octet-stream" --data-binary "@$mapping" >/dev/null
  ok "Mapping file attached to versionCode $version_code"
else
  warn "No R8 mapping file at $mapping — Play will flag the bundle as lacking a deobfuscation file."
fi

# ─── 3. assign to the track with bilingual release notes ─────────────────────
header "Assign to track '$track' ($status)"
track_payload=$(jq -cn \
  --arg track "$track" --arg vc "$version_code" --arg status "$status" \
  --arg en "$notes_en" --arg da "$notes_da" \
  '{track:$track, releases:[{versionCodes:[$vc], status:$status, releaseNotes:[
      {language:"en-GB", text:$en},
      {language:"da-DK", text:$da}
    ]}]}')
http PUT "$api/edits/$edit_id/tracks/$track" \
  -H "Content-Type: application/json" -d "$track_payload" >/dev/null
ok "v$version (versionCode $version_code) staged on '$track' with en-GB + da-DK notes"

# ─── 4. commit (or discard on --dry-run) ─────────────────────────────────────
if [ "$dry_run" -eq 1 ]; then
  header "Dry run — discarding edit"
  http DELETE "$api/edits/$edit_id" >/dev/null
  ok "Edit discarded. Nothing was published. Auth + upload + notes all validated."
  exit 0
fi

if [ "$assume_yes" -ne 1 ]; then
  printf '\n%sPublish v%s (versionCode %s) to track "%s" as %s for testers? [y/N] %s' \
    "$c_bold" "$version" "$version_code" "$track" "$status" "$c_reset"
  read -r reply
  if [[ ! "$reply" =~ ^[Yy]$ ]]; then
    http DELETE "$api/edits/$edit_id" >/dev/null
    warn "Aborted — edit discarded. Nothing was published."
    exit 1
  fi
fi

header "Commit"
http POST "$api/edits/$edit_id:commit" >/dev/null
ok "Committed. v$version is live on the '$track' track for closed testers."
echo
echo "  ${c_bold}Track:${c_reset} $track    ${c_bold}versionCode:${c_reset} $version_code    ${c_bold}status:${c_reset} $status"

# ─── 5. read back what the store actually holds ──────────────────────────────
# Everything above verified what was *uploaded*. This verifies what testers get.
header "Read back"
tracks_json=$(read_tracks_json) || {
  err "Play HAS the bundle, but the tracks could not be read, so it is not known what testers get."
  err "Do not upload again. Look later: bash scripts/upload-aab-to-play.sh --audit-tracks"
  exit 4
}
print_track_report "$tracks_json"
echo

landed=$(track_serves_version "$tracks_json" "$track" "$version_code")
if [ "$status" = "draft" ]; then
  warn "Staged as a draft — no active release on '$track' by design; finish it in the Console."
elif [ "$landed" -eq 0 ]; then
  err "'$track' does not report an active release carrying versionCode $version_code."
  err "The commit returned success, so check Play Console → Testing → $track."
  exit 4
else
  ok "'$track' serves versionCode $version_code."
fi

if ! assert_no_outranking_release "$tracks_json"; then
  err ""
  err "The upload itself succeeded — this failure is about DELIVERY, not the build."
  exit 3
fi
ok "No track outranking '$track' holds an active release — testers get this build."
echo
echo "  Watch rollout at Play Console → Testing → ${track}."
