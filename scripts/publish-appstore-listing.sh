#!/usr/bin/env bash
# publish-appstore-listing.sh — compare the App Store page with the copy in
# docs/play_store-retain/PLAY_STORE_DESCRIPTIONS.md, and optionally write it.
#
# It covers the name, the subtitle, the privacy policy address, the description,
# the keywords and the promotional text, in both languages. The name is
# "12 Steps App" in English and "12 Trins App" in Danish, nothing added.
#
# Apple freezes a LIVE (READY_FOR_SALE) version: all but the promotional text
# changes only on a version that is being prepared, so make that version first
# (create-appstore-version.sh). What is frozen is reported and left alone.
#
# Usage:
#   bash scripts/publish-appstore-listing.sh         # report only
#   bash scripts/publish-appstore-listing.sh --yes   # write what can change
#   bash scripts/publish-appstore-listing.sh --pictures build/store_pictures
#                                                    # also the pictures
#
# --pictures takes <folder>/<app-store-iphone|app-store-ipad>/<language>/*.png,
# shown in the order of their names, for the version in pubspec.yaml. Test
# store_pictures draws them, see docs/deployment.md "Store pictures".
#
# Credentials: ./local_files/AuthKey_<KEYID>.p8 (the Key ID is the filename) + ./local_files/asc_issuer,
# both git-ignored — the same pair upload-ipa-to-testflight.sh uses.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/lib/common.sh

apply=0; pictures=""
while (( $# )); do
  case "$1" in
    -y|--yes) apply=1 ;;
    --pictures) shift; pictures="${1:?--pictures needs a folder}" ;;
    -h|--help) usage; exit 0 ;;
    *) echo "unknown flag: $1" >&2; exit 2 ;;
  esac
  shift
done

[ -z "$pictures" ] || [ -d "$pictures" ] || { echo "no such folder: $pictures" >&2; exit 1; }
# The pictures show the app of the release.
[ -z "$pictures" ] || [ "$apply" -eq 0 ] || release_gate
listing=$(python3 scripts/lib/store-listing.py --store app-store)

asc_credentials
ASC_LISTING="$listing" ASC_APPLY="$apply" \
  node scripts/lib/asc-listing.mjs
if [ -n "$pictures" ]; then
  ASC_VERSION="$(pubspec_version)" ASC_PICTURES="$pictures" ASC_APPLY="$apply" \
    node scripts/lib/asc-pictures.mjs
fi
