#!/usr/bin/env bash
# create-appstore-version.sh — create the App Store version record for the
# release in pubspec.yaml, so attach-appstore-build.sh and
# set-appstore-release-notes.sh have something to write to.
#
# After a version goes READY_FOR_SALE nothing creates the next one; this is the
# "+" button in App Store Connect. Idempotent — an existing editable record is
# left alone. Does NOT attach a build or submit anything.
#
# Usage:
#   bash scripts/create-appstore-version.sh          # dry run
#   bash scripts/create-appstore-version.sh --yes    # create
#   bash scripts/create-appstore-version.sh --version 2.3.9
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/lib/common.sh

apply=0; version=""
while (( $# )); do
  case "$1" in
    --version) shift; version="${1:?--version needs a value}" ;;
    -y|--yes)  apply=1 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "unknown flag: $1" >&2; exit 2 ;;
  esac
  shift
done

[ -n "$version" ] || version=$(pubspec_version)

asc_credentials
ASC_VERSION="$version" ASC_APPLY="$apply" \
  node scripts/lib/asc-create-version.mjs
