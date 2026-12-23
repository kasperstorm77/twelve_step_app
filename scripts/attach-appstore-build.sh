#!/usr/bin/env bash
# attach-appstore-build.sh — point the pending App Store version at a build.
#
# Uploading to TestFlight does NOT attach the build to the version. That is a
# separate relationship, and it is the one that decides what reviewers and the
# public get. It is also invisible from every other command, which is how a
# pending version sat on build 108 while TestFlight had 112.
#
# Defaults to the version and build in pubspec.yaml, so "attach what I just
# built" is the no-argument case.
#
# Usage:
#   bash scripts/attach-appstore-build.sh          # dry run
#   bash scripts/attach-appstore-build.sh --yes    # attach
#   bash scripts/attach-appstore-build.sh --version 2.3.5 --build 113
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

asc_credentials
ASC_VERSION="$version" ASC_BUILD="$build" ASC_APPLY="$apply" \
  node scripts/lib/asc-attach-build.mjs
