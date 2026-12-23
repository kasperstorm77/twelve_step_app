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
#
# Credentials: ./local_files/AuthKey_<KEYID>.p8 (the Key ID is the filename) + ./local_files/asc_issuer,
# both git-ignored — the same pair upload-ipa-to-testflight.sh uses.
set -euo pipefail
cd "$(dirname "$0")/.."

apply=0
while (( $# )); do
  case "$1" in
    -y|--yes) apply=1 ;;
    -h|--help) sed -n '2,18p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown flag: $1" >&2; exit 2 ;;
  esac
  shift
done

listing=$(python3 scripts/lib/store-listing.py --store app-store)

key="${ASC_KEY:-$(ls local_files/AuthKey_*.p8 2>/dev/null | head -1)}"
[ -n "$key" ] && [ -f "$key" ] || { echo "local_files/AuthKey_<KEYID>.p8 not found" >&2; exit 1; }
[ -f local_files/asc_issuer ] || { echo "./local_files/asc_issuer not found" >&2; exit 1; }
command -v node >/dev/null 2>&1 || { echo "node 18+ required" >&2; exit 1; }

ASC_KEY="$key" \
ASC_KEY_ID="$(basename "$key" | sed -E 's/^AuthKey_(.+)\.p8$/\1/')" \
ASC_ISSUER_ID="$(tr -d ' \n' < local_files/asc_issuer)" \
ASC_LISTING="$listing" \
ASC_APPLY="$apply" \
  node scripts/lib/asc-listing.mjs
