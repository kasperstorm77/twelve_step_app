#!/usr/bin/env bash
# appstore-status.sh — read-only: what would I be submitting to the App Store?
#
# Prints every recent version, its state, the BUILD attached to it, and each
# locale's screenshot count and keywords, because the pending version's attached
# build can quietly be several builds old. submit-appstore-version.sh submits.
#
# Usage: bash scripts/appstore-status.sh
# Credentials: ./local_files/AuthKey_<KEYID>.p8 + ./local_files/asc_issuer (git-ignored), the same pair
# upload-ipa-to-testflight.sh uses.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/lib/common.sh
case "${1:-}" in -h|--help) usage; exit 0 ;; esac
asc_credentials
node scripts/lib/asc-status.mjs
