#!/usr/bin/env bash
# promote-play-release.sh — put a versionCode that is ALREADY on Google Play
# onto the PRODUCTION track, with the bilingual notes from release.md.
#
# The sibling scripts/upload-aab-to-play.sh uploads a bundle and hard-pins the
# closed `alpha` track — production is deliberately not a destination for it
# (ADR-0010). This script is the explicit, separate step that
# promotes an alpha-tested build: it uploads nothing, and it will only ever
# name a versionCode Play already holds.
#
#   edits.insert → tracks.update(production) → edits.commit → read back
#
# Defaults: versionCode from pubspec.yaml's +BUILD, full rollout (status
# "completed"). `--rollout 0.2` stages a staged rollout to 20 % ("inProgress")
# instead — finish it in Play Console. Dry run unless --yes.
#
# Usage:
#   bash scripts/promote-play-release.sh                # dry run: validate, stage, discard
#   bash scripts/promote-play-release.sh --yes          # promote to production (100 %)
#   bash scripts/promote-play-release.sh --rollout 0.2 --yes
#   bash scripts/promote-play-release.sh --version-code 117 --yes
#   bash scripts/promote-play-release.sh --draft --yes    # stage a DRAFT on production; press "Start rollout" in the Console
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/lib/common.sh

readonly track="production"
key="${PLAY_SERVICE_ACCOUNT_JSON:-local_files/play-service-account.json}"
notes_file="release.md"
package="dk.stormstyrken.twelvestepsapp"
version_code=""
rollout=""
draft=0
skip_validate=0
assume_yes=0

while (( $# )); do
  case "$1" in
    --version-code) shift; version_code="${1:?--version-code needs a value}" ;;
    --rollout)      shift; rollout="${1:?--rollout needs a fraction in (0,1)}" ;;
    --draft)        draft=1 ;;
    --skip-validate) skip_validate=1 ;;   # diagnostic: go straight to commit (Play validates on commit anyway)
    --key)          shift; key="${1:?--key needs a path}" ;;
    --notes)        shift; notes_file="${1:?--notes needs a path}" ;;
    --package)      shift; package="${1:?--package needs a value}" ;;
    -y|--yes)       assume_yes=1 ;;
    -h|--help)      usage; exit 0 ;;
    --track)        err "--track is not a flag: this script promotes to production only."; exit 2 ;;
    *) err "unknown flag: $1"; exit 2 ;;
  esac
  shift
done

for tool in jq curl openssl; do
  command -v "$tool" >/dev/null || { err "$tool is required"; exit 1; }
done
[ -f "$key" ] || { err "service-account key not found: $key"; exit 1; }
[ "$assume_yes" -eq 0 ] || release_gate

# ─── version + notes ─────────────────────────────────────────────────────────
header "Release"
[ -n "$version_code" ] || version_code=$(pubspec_build)
[[ "$version_code" =~ ^[0-9]+$ ]] || { err "versionCode must be numeric, got '$version_code'"; exit 1; }

status="completed"; fraction_json="null"
if [ "$draft" -eq 1 ] && [ -n "$rollout" ]; then err "--draft and --rollout are mutually exclusive"; exit 2; fi
[ "$draft" -eq 1 ] && status="draft"
if [ -n "$rollout" ]; then
  awk -v f="$rollout" 'BEGIN{exit !(f>0 && f<1)}' || { err "--rollout must be a fraction strictly between 0 and 1"; exit 1; }
  status="inProgress"; fraction_json="$rollout"
fi

read_play_notes "$notes_file"
ok "v$version → versionCode $version_code → '$track' ($status${rollout:+, $rollout of users})"

play_sign_in "$key" "$package"

print_track_report() {
  jq -r '.tracks[]? | .track as $t | (.releases // []) | if length == 0 then "  \($t)\t(no releases)" else
    .[] | "  \($t)\t\(.status // "?")  versionCode=\((.versionCodes // []) | join(",") | if . == "" then "-" else . end)  \(.name // "")" end' <<<"$1" \
    | awk -F'\t' '{printf "  %-12s %s\n", $1, $2}'
}
serves() { # $1=tracks json $2=track $3=code $4=status-set → count of matching releases carrying the code
  jq -r --arg t "$2" --arg vc "$3" --arg want "$4" '[.tracks[]? | select(.track == $t) | (.releases // [])[]
    | select(.status as $s | $want | split(",") | index($s))
    | select((.versionCodes // []) | map(tostring) | index($vc))] | length' <<<"$1"
}

# ─── 1. open an edit and prove Play already holds the bundle ─────────────────
header "Open edit"
edit_id=$(http POST "$api/edits" | jq -r .id)
ok "Edit $edit_id"
before=$(http GET "$api/edits/$edit_id/tracks")
print_track_report "$before"
if ! http GET "$api/edits/$edit_id/bundles" | jq -e --arg vc "$version_code" '[.bundles[]? | select((.versionCode|tostring) == $vc)] | length > 0' >/dev/null; then
  http DELETE "$api/edits/$edit_id" >/dev/null
  err "Play holds no bundle with versionCode $version_code — upload it with scripts/upload-aab-to-play.sh first."
  exit 1
fi
ok "Play holds bundle versionCode $version_code"
current_prod=$(jq -r '[.tracks[]? | select(.track=="production") | (.releases // [])[] | select(.status=="completed" or .status=="inProgress") | (.versionCodes // [])[]] | map(tonumber) | max // 0' <<<"$before")
if [ "$version_code" -le "$current_prod" ]; then
  http DELETE "$api/edits/$edit_id" >/dev/null
  err "production already serves versionCode $current_prod ≥ $version_code — nothing to promote."
  exit 1
fi

# ─── 2. stage the production release ────────────────────────────────────────
header "Assign to track '$track' ($status)"
track_payload=$(jq -cn --arg track "$track" --arg vc "$version_code" --arg status "$status" \
  --argjson fraction "$fraction_json" --arg en "$notes_en" --arg da "$notes_da" \
  '{track:$track, releases:[({versionCodes:[$vc], status:$status, releaseNotes:[
      {language:"en-GB", text:$en}, {language:"da-DK", text:$da}]}
    + (if $fraction == null then {} else {userFraction:$fraction} end))]}')
http PUT "$api/edits/$edit_id/tracks/$track" -H "Content-Type: application/json" -d "$track_payload" >/dev/null
ok "v$version (versionCode $version_code) staged on '$track' with en-GB + da-DK notes"

# ─── 3. validate, then commit or discard ─────────────────────────────────────
if [ "$skip_validate" -eq 0 ]; then
  header "Validate edit"
  http POST "$api/edits/$edit_id:validate" >/dev/null
  ok "Play accepts the edit (listing, policy and bundle checks passed)"
fi

if [ "$assume_yes" -ne 1 ]; then
  header "Dry run — discarding edit"
  http DELETE "$api/edits/$edit_id" >/dev/null
  ok "Edit discarded. Nothing was published. Re-run with --yes to promote."
  exit 0
fi

header "Commit"
http POST "$api/edits/$edit_id:commit" >/dev/null
ok "Committed. v$version (versionCode $version_code) is on '$track' ($status)."

# ─── 4. read back ────────────────────────────────────────────────────────────
header "Read back"
read_back_failed() {
  err "The promotion was sent, but the tracks could not be read back. Look at Play Console → Production."
  exit 4
}
eid=$(http POST "$api/edits" | jq -r .id) || read_back_failed
after=$(http GET "$api/edits/$eid/tracks") || read_back_failed
# An edit that is not discarded expires by itself.
(http DELETE "$api/edits/$eid" >/dev/null) || true
print_track_report "$after"
echo
if [ "$status" = "draft" ]; then
  if [ "$(serves "$after" "$track" "$version_code" "draft")" -gt 0 ]; then
    ok "'$track' holds versionCode $version_code as a DRAFT — nothing is live yet."
    echo "  Play Console → Production → Releases → the draft → Review release → Start rollout."
  else
    err "'$track' does not report a draft carrying versionCode $version_code — check Play Console → Production."
    exit 4
  fi
elif [ "$(serves "$after" "$track" "$version_code" "inProgress,completed")" -gt 0 ]; then
  ok "'$track' serves versionCode $version_code."
  [ "$status" = "inProgress" ] && warn "Staged rollout at $rollout — raise it to 100 % in Play Console → Production."
  echo "  Watch review + rollout at Play Console → Production."
else
  err "'$track' does not report an active release carrying versionCode $version_code — check Play Console → Production."
  exit 4
fi
