#!/usr/bin/env bash
# submit-appstore-version.sh — send the prepared App Store version to App Review.
#
# Only on the owner's order for the release. The dry run shows the version, its
# build, notes and pictures, and stops when one is missing. --yes submits it,
# to go on sale by itself once Apple approves, and reads the state back.
#
# Defaults to the version and build in pubspec.yaml.
#
# Usage:
#   bash scripts/submit-appstore-version.sh          # dry run
#   bash scripts/submit-appstore-version.sh --yes    # submit
#   bash scripts/submit-appstore-version.sh --version 2.3.5 --build 113
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/lib/common.sh

apply=0; version=""; build=""
while (( $# )); do
  case "$1" in
    --version) shift; version="${1:?--version needs a value}" ;;
    --build)   shift; build="${1:?--build needs a value}" ;;
    -y|--yes)  apply=1 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "unknown flag: $1" >&2; exit 2 ;;
  esac
  shift
done

[ -n "$version" ] || version=$(pubspec_version)
[ -n "$build" ]   || build=$(pubspec_build)
[ "$apply" -eq 0 ] || release_gate

asc_credentials
ASC_VERSION="$version" ASC_BUILD="$build" ASC_APPLY="$apply" \
  node scripts/lib/asc-submit-review.mjs
