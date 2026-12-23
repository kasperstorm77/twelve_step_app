#!/usr/bin/env bash
# set-appstore-release-notes.sh — write the App Store version's "What's New"
# for every locale, from the top block of release.md.
#
# This is the STORE PAGE's release notes (appStoreVersionLocalizations.whatsNew),
# not TestFlight's "What to Test" (that is upload-ipa-to-testflight.sh). Nothing
# used to write it, so it drifted: the Danish locale carried English notes and
# en-GB carried none, while both descriptions were correctly localized.
#
# Usage:
#   bash scripts/set-appstore-release-notes.sh            # dry run
#   bash scripts/set-appstore-release-notes.sh --yes      # write
#   bash scripts/set-appstore-release-notes.sh --version 2.3.5
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/lib/common.sh

apply=0
version=""
notes_file="release.md"
while (( $# )); do
  case "$1" in
    --version) shift; version="${1:?--version needs a value}" ;;
    --notes)   shift; notes_file="${1:?--notes needs a path}" ;;
    -y|--yes)  apply=1 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "unknown flag: $1" >&2; exit 2 ;;
  esac
  shift
done

# Default to the version in the build SSOT, so notes can't be attached to the
# wrong version by accident.
[ -n "$version" ] || version=$(pubspec_version)

en=$(notes_block "$notes_file" "en-GB"); da=$(notes_block "$notes_file" "da-DK")
[ -n "$en" ] && [ -n "$da" ] || { echo "could not read <en-GB>/<da-DK> from $notes_file" >&2; exit 1; }

top=$(notes_version "$notes_file")
if [ "$top" != "$version" ]; then
  echo "release.md's top block is $top but targeting $version — refusing to attach stale notes" >&2
  exit 1
fi

asc_credentials
ASC_VERSION="$version" ASC_APPLY="$apply" \
ASC_NOTES_JSON="$(jq -n --arg en "$en" --arg da "$da" '{"en-GB":$en,"da-DK":$da}')" \
  node scripts/lib/asc-version-notes.mjs
