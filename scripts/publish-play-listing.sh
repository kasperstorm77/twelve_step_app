#!/usr/bin/env bash
# publish-play-listing.sh — replace the Google Play *store listing* text
# (title, short description, full description) for en-GB and da-DK with the
# copy in docs/play_store-retain/PLAY_STORE_DESCRIPTIONS.md.
#
# This is the listing, NOT a release. It ships no APK/AAB and touches no track:
#
#   edits.insert → listings.update ×N → edits.validate → edits.commit
#
# The copy is prose someone wrote and reviewed, so it is read out of the doc
# rather than retyped here — scripts/lib/store-listing.py parses it and enforces
# Play's limits (title 30, short 80, full 4000). The doc is hard-wrapped at ~78
# columns like every other document in this repository; Play renders newlines
# literally, so paragraphs and bullets are unwrapped before sending. Use
# --verbatim to send the doc's own line breaks instead, and --dry-run to read
# exactly what would go up.
#
# Permission: the service account needs **"Manage store presence"** on this app
# (Play Console → Users & permissions → the account → App permissions). With
# only "Release to testing tracks", listings.update returns 200 and then
# edits:validate fails 403 — the write looks fine right up until the commit.
#
# Usage:
#   bash scripts/publish-play-listing.sh --dry-run   # print the copy, commit nothing
#   bash scripts/publish-play-listing.sh             # publish (prompts first)
#   bash scripts/publish-play-listing.sh --yes       # publish without the prompt
#   bash scripts/publish-play-listing.sh --verbatim  # keep the doc's line breaks
#   bash scripts/publish-play-listing.sh --pictures build/store_pictures/play
#                                                    # also replace the pictures
#
# --pictures takes <folder>/<language>/<type>/*.png, such as
# en-GB/phoneScreenshots/01_fourth_step.png, and shows them in the order of
# their names. A type without a folder is left alone, an empty one is refused.
# --remove <language>/<type> empties one type in the store; repeat it for more.

set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/lib/common.sh

key="${PLAY_SERVICE_ACCOUNT_JSON:-local_files/play-service-account.json}"
package="dk.stormstyrken.twelvestepsapp"
dry_run=0
assume_yes=0
verbatim=0
titles_only=0
pictures=""
remove=""
picture_types="phoneScreenshots sevenInchScreenshots tenInchScreenshots featureGraphic icon"

while (( $# )); do
  case "$1" in
    --key)      shift; key="${1:?--key needs a path}" ;;
    --package)  shift; package="${1:?--package needs a value}" ;;
    --dry-run)  dry_run=1 ;;
    --titles-only) titles_only=1 ;;
    --pictures) shift; pictures="${1:?--pictures needs a folder}" ;;
    --remove)   shift; remove="$remove ${1:?--remove needs <language>/<type>}" ;;
    --verbatim) verbatim=1 ;;
    -y|--yes)   assume_yes=1 ;;
    -h|--help)  usage; exit 0 ;;
    *) err "unknown flag: $1"; exit 2 ;;
  esac
  shift
done

# The pictures show the app of the release.
[ -z "$pictures" ] || [ "$dry_run" -eq 1 ] || release_gate

header "Pre-flight"
for tool in jq curl openssl python3; do
  command -v "$tool" >/dev/null 2>&1 || { err "$tool not on PATH — required."; exit 1; }
done
ok "jq / curl / openssl / python3 present"

[ -f "$key" ] || { err "Service-account key not found: $key"; exit 1; }
jq -e '.client_email and .private_key' "$key" >/dev/null 2>&1 \
  || { err "$key is not a valid service-account JSON."; exit 1; }
ok "Service-account key: $key ($(jq -r .client_email "$key"))"
ok "Play package: $package"

header "Listing copy"
# Built as a string, not an array: macOS ships bash 3.2, where expanding an
# EMPTY array under `set -u` is itself an "unbound variable" error.
parse_flag=""
[ "$verbatim" -eq 1 ] && parse_flag="--verbatim"
if ! listings=$(python3 scripts/lib/store-listing.py $parse_flag); then
  err "Could not read the listing copy (see above)."
  exit 1
fi
languages=$(jq -r 'keys[]' <<<"$listings")
[ -n "$languages" ] || { err "No languages parsed out of the doc."; exit 1; }

while IFS= read -r lang; do
  t=$(jq -r --arg l "$lang" '.[$l].title' <<<"$listings")
  s=$(jq -r --arg l "$lang" '.[$l].short' <<<"$listings")
  f=$(jq -r --arg l "$lang" '.[$l].full'  <<<"$listings")
  printf '  %s%s%s  title %s/30 · short %s/80 · full %s/4000\n' \
    "$c_bold" "$lang" "$c_reset" "${#t}" "${#s}" "${#f}"
done <<<"$languages"
ok "Copy parsed and within Play's limits"

# Every picture mistake is found here, before an edit is opened.
if [ -n "$pictures" ]; then
  [ -d "$pictures" ] || { err "No such picture folder: $pictures"; exit 1; }
  while IFS= read -r lang; do
    [ -d "$pictures/$lang" ] || { err "$pictures has no folder for $lang"; exit 1; }
  done <<<"$languages"
  while IFS= read -r folder; do
    lang=$(basename "$(dirname "$folder")"); type=$(basename "$folder")
    grep -qxF "$lang" <<<"$languages" || { err "unknown language folder: $folder"; exit 1; }
    [[ " $picture_types " == *" $type "* ]] || { err "unknown picture type: $folder"; exit 1; }
    others=$(find "$folder" -type f ! -name '*.png' ! -name '.DS_Store')
    [ -z "$others" ] || { err "only .png is sent, but there is: $others"; exit 1; }
    [ -n "$(find "$folder" -name '*.png')" ] || { err "no pictures in $folder"; exit 1; }
  done < <(find "$pictures" -mindepth 2 -maxdepth 2 -type d | sort)
fi
for target in $remove; do
  grep -qxF "${target%%/*}" <<<"$languages" && [[ " $picture_types " == *" ${target#*/} "* ]] \
    || { err "--remove does not know: $target"; exit 1; }
  [ -z "$pictures" ] || [ ! -d "$pictures/$target" ] \
    || { err "$target is both sent and removed"; exit 1; }
done

if [ "$dry_run" -eq 1 ]; then
  header "Dry run — the exact text that would be published"
  while IFS= read -r lang; do
    printf '\n%s──── %s ────%s\n' "$c_bold$c_cyan" "$lang" "$c_reset"
    jq -r --arg l "$lang" '"TITLE\n" + .[$l].title + "\n\nSHORT\n" + .[$l].short + "\n\nFULL\n" + .[$l].full' <<<"$listings"
  done <<<"$languages"
fi

explain_403() {
  err ""
  err "403 here almost always means the service account lacks"
  err "\"Manage store presence\" on this app. Releasing to testing tracks"
  err "is a different permission — writing the listing succeeds without it,"
  err "and only edits:validate/commit fails."
}
play_sign_in "$key" "$package"

header "Open edit"
edit_id=$(http POST "$api/edits" | jq -r .id)
ok "Edit $edit_id"

header "Live now, against the copy"
# "<" is what the store holds, ">" is what would replace it.
live_languages=$(http GET "$api/edits/$edit_id/listings" | jq -r '.listings[]?.language')
for lang in $live_languages; do
  live=$(http GET "$api/edits/$edit_id/listings/$lang")
  printf '\n  %s%s%s\n' "$c_bold" "$lang" "$c_reset"
  for field in title:title short:shortDescription full:fullDescription; do
    ours=$(jq -r --arg l "$lang" --arg f "${field%%:*}" '.[$l][$f] // ""' <<<"$listings")
    theirs=$(jq -r --arg f "${field##*:}" '.[$f] // ""' <<<"$live")
    if [ "$ours" = "$theirs" ]; then
      echo "    ${field%%:*}: the same"
    else
      echo "    ${field%%:*}: differs"
      diff <(printf '%s\n' "$theirs") <(printf '%s\n' "$ours") | sed 's/^/      /' || true
    fi
  done
  for type in $picture_types; do
    http GET "$api/edits/$edit_id/listings/$lang/$type" \
      | jq -r --arg t "$type" '(.images // []) | "    \($t): \(length)", (to_entries[] | "      \(.key + 1) \(.value.sha256[0:12]) \(.value.url)")'
  done
done

header "Write the listings"
while IFS= read -r lang; do
  # --titles-only rewrites the name and nothing else. Play's listings.update
  # replaces the whole resource, so the live short/full descriptions are read
  # back and sent verbatim rather than dropped.
  if [ "$titles_only" -eq 1 ]; then
    live=$(http GET "$api/edits/$edit_id/listings/$lang")
    payload=$(jq -c --arg l "$lang" --arg t "$(jq -r --arg l "$lang" '.[$l].title' <<<"$listings")" \
      '{language:$l, title:$t, shortDescription:(.shortDescription // ""), fullDescription:(.fullDescription // "")}' \
      <<<"$live")
  else
    payload=$(jq -c --arg l "$lang" \
      '{language:$l, title:.[$l].title, shortDescription:.[$l].short, fullDescription:.[$l].full}' \
      <<<"$listings")
  fi
  http PUT "$api/edits/$edit_id/listings/$lang" \
    -H "Content-Type: application/json" -d "$payload" >/dev/null
  ok "$lang written"
done <<<"$languages"

if [ -n "$pictures" ]; then
  header "Replace the pictures"
  while IFS= read -r lang; do
    for type in $picture_types; do
      folder="$pictures/$lang/$type"
      [ -d "$folder" ] || continue
      http DELETE "$api/edits/$edit_id/listings/$lang/$type" >/dev/null
      count=0
      for file in "$folder"/*.png; do
        sent=$(http POST "$upload_api/edits/$edit_id/listings/$lang/$type?uploadType=media" \
          -H "Content-Type: image/png" --data-binary "@$file" | jq -r .image.sha256)
        [ "$sent" = "$(shasum -a 256 "$file" | cut -d' ' -f1)" ] \
          || { err "$file did not arrive whole"; exit 1; }
        count=$((count + 1))
      done
      ok "$lang $type: $count"
    done
  done <<<"$languages"
fi

for target in $remove; do
  http DELETE "$api/edits/$edit_id/listings/$target" >/dev/null
  ok "$target: emptied"
done

header "Validate"
# This is the step that fails 403 without "Manage store presence" — the writes
# above return 200 either way, so a green run up to here proves nothing.
http POST "$api/edits/$edit_id:validate" >/dev/null
ok "Edit validates"

if [ "$dry_run" -eq 1 ]; then
  header "Dry run — discarding edit"
  http DELETE "$api/edits/$edit_id" >/dev/null
  ok "Edit discarded. Nothing was published. Auth + write + validate all passed."
  exit 0
fi

if [ "$assume_yes" -ne 1 ]; then
  printf '\n%sReplace the live Play store listing for %s? This is public. [y/N] %s' \
    "$c_bold" "$(tr '\n' ' ' <<<"$languages")" "$c_reset"
  if [ -n "$pictures$remove" ]; then
    printf '\nPictures from: %s. Emptied:%s ' "${pictures:-none}" "${remove:- none}"
  fi
  read -r reply
  if [[ ! "$reply" =~ ^[Yy]$ ]]; then
    http DELETE "$api/edits/$edit_id" >/dev/null
    warn "Aborted — edit discarded. The live listing is unchanged."
    exit 1
  fi
fi

header "Commit"
http POST "$api/edits/$edit_id:commit" >/dev/null
ok "Committed — the live Play listing now shows this copy."

header "Read back"
# A committed edit can no longer be read, so open one throwaway edit, compare
# what the store now holds against what we sent, and discard it. Verifying the
# commit returned 200 would only prove the request was accepted.
verify_id=$(http POST "$api/edits" | jq -r .id)
mismatch=0
while IFS= read -r lang; do
  live=$(http GET "$api/edits/$verify_id/listings/$lang")
  fields="title:title short:shortDescription full:fullDescription"
  [ "$titles_only" -eq 1 ] && fields="title:title"
  for field in $fields; do
    ours=$(jq -r --arg l "$lang" --arg f "${field%%:*}" '.[$l][$f]' <<<"$listings")
    theirs=$(jq -r --arg f "${field##*:}" '.[$f] // ""' <<<"$live")
    if [ "$ours" != "$theirs" ]; then
      err "$lang ${field%%:*} does not match what was sent"
      mismatch=1
    fi
  done
  for type in $picture_types; do
    if [ -n "$pictures" ] && [ -d "$pictures/$lang/$type" ]; then
      ours=$(shasum -a 256 "$pictures/$lang/$type"/*.png | cut -d' ' -f1)
    elif [[ " $remove " == *" $lang/$type "* ]]; then
      ours=""
    else
      continue
    fi
    theirs=$(http GET "$api/edits/$verify_id/listings/$lang/$type" | jq -r '.images[]?.sha256')
    if [ "$ours" != "$theirs" ]; then
      err "$lang $type does not match what was sent"
      mismatch=1
    fi
  done
  if [ "$mismatch" -eq 0 ]; then ok "$lang matches"; fi
done <<<"$languages"
http DELETE "$api/edits/$verify_id" >/dev/null

if [ "$mismatch" -ne 0 ]; then
  err "The live listing is not what this script sent — check Play Console."
  exit 4
fi

echo
say "Live listing updated. The store page can take a few minutes to reflect it:"
echo "  https://play.google.com/store/apps/details?id=$package"
