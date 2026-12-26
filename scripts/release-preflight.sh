#!/usr/bin/env bash
# release-preflight.sh — may this be released? Read-only.
#
# It shows the version, what the stores hold and which work people do not have
# yet, and says what holds the release: every task in the plan above "Nice to
# have" that does not only wait for the store.
#
# With --upload it is the last look before anything is sent, and also wants
# everything committed and pushed, the notes of this version, a green
# release-checks.sh on this commit, and the app as it was in the release commit.
#
# Usage:
#   bash scripts/release-preflight.sh            # the gate of a release
#   bash scripts/release-preflight.sh --upload   # before the uploads
#
# Exit 0: nothing holds it. Exit 1: something does, and each reason is named.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/lib/common.sh

upload=0
case "${1:-}" in
  "") ;;
  --upload) upload=1 ;;
  -h|--help) usage; exit 0 ;;
  *) err "unknown flag: $1"; exit 2 ;;
esac
holds=0
hold() { err "$*"; holds=$((holds + 1)); }

# What of pubspec.yaml ends up in the app: not the number, nor what only the
# tests and tools use.
app_packages() { sed -e '/^version:/d' -e '/^dev_dependencies:/,/^flutter:/d'; }

git fetch -q origin
version=$(pubspec_version); build=$(pubspec_build)

header "Repository"
echo "  pubspec.yaml: $version ($build), commit $(git rev-parse --short HEAD)"
changes=$(git status --porcelain)
ahead=$(git rev-list --count origin/main..HEAD); behind=$(git rev-list --count HEAD..origin/main)
[ -z "$changes" ] || { warn "not committed:"; printf '%s\n' "$changes" | sed 's/^/    /'; }
[ "$ahead" -eq 0 ] || warn "$ahead commits are not on origin/main"
[ "$behind" -eq 0 ] || hold "origin/main has $behind commits that are not here"
if [ "$upload" -eq 1 ]; then
  [ -z "$changes" ] || hold "not everything is committed"
  [ "$ahead" -eq 0 ] || hold "not everything is pushed"
  [ "$(notes_version release.md)" = "$version" ] || hold "the top notes in release.md are not of $version"
  [ -f "build/release-checks/$(git rev-parse HEAD).ok" ] || hold "release-checks.sh is not green on this commit"
fi

header "The app since the last release commit"
released=$(git log -1 --format=%H --grep='^release: ')
echo "  $(git log -1 --format='%h %s' "$released")"
work=$(git log --oneline "$released..HEAD" -- lib assets android ios)
[ -z "$work" ] || printf '%s\n' "$work" | sed 's/^/    /'
if [ -n "$work" ] \
  || [ "$(git show "$released:pubspec.yaml" | app_packages)" != "$(git show HEAD:pubspec.yaml | app_packages)" ]; then
  if [ "$upload" -eq 1 ]; then hold "the app is not the one of the release commit"; else warn "people do not have this yet"; fi
else
  echo "  the same app"
fi

header "Plan"
tasks=$(awk -F'|' '
  /^## Index/ { index_table = 1; next }
  /^## / || /Nice to have/ { index_table = 0 }
  index_table && $2 ~ /\[/ {
    id = $2; sub(/^[^[]*\[/, "", id); sub(/\].*/, "", id)
    state = $6; gsub(/^ +| +$/, "", state)
    print id "|" state
  }' docs/implementation_plan.md)
grep -q '^## Index' docs/implementation_plan.md || hold "the plan has no index, so nobody can tell what is open"
[ -n "$tasks" ] || echo "  nothing above nice to have"
while IFS='|' read -r id state; do
  [ -n "$id" ] || continue
  if [ "$state" = "waits for the store" ]; then ok "$id: $state"; else hold "$id: $state"; fi
done <<<"$tasks"

header "Google Play"
if play=$(bash scripts/upload-aab-to-play.sh --audit-tracks 2>&1); then
  grep -E '^  (internal|alpha|production) ' <<<"$play" || hold "the tracks of Google Play could not be read"
else
  hold "Google Play did not answer:"; tail -3 <<<"$play" >&2
fi

header "App Store"
if apple=$(bash scripts/appstore-status.sh 2>&1); then
  grep -E '^version |build attached' <<<"$apple" || hold "the versions at Apple could not be read"
else
  hold "Apple did not answer:"; tail -3 <<<"$apple" >&2
fi

echo
if [ "$holds" -gt 0 ]; then err "Held by $holds. Finish each one first; none of them is left for later."; exit 1; fi
ok "Nothing holds $version ($build)."
