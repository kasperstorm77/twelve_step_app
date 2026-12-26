#!/usr/bin/env bash
# release-preflight.sh — may this be released? Read-only.
#
# It shows the version, what the stores hold and which work people do not have
# yet, and says what holds the release: every task in the plan above "Nice to
# have" that does not only wait for the store.
#
# With --upload it is the last look before anything is sent. The scripts that
# send call it themselves and stop when it does not pass. It also wants:
#   - everything committed and pushed, and the documents in order;
#   - release-checks.sh green on this commit, or on one that differs only in
#     documents;
#   - the notes of this version, in both languages and short enough;
#   - the app as it was in the release commit;
#   - 42 store pictures, drawn after the last change to the app;
#   - the release's own task in the plan, with the texts, the pictures and the
#     round on both phones ticked.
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
  (read_play_notes release.md) || hold "the notes in release.md are not ready"
  python3 scripts/check-docs.py >/dev/null || hold "check-docs.py finds faults"
  # The notes, the store texts and the policy can change after the checks.
  flutter test test/naming_rule_test.dart >/dev/null 2>&1 || hold "naming_rule_test.dart fails: a text names what it must not"
  green=""
  for mark in build/release-checks/*.ok; do
    [ -f "$mark" ] || continue
    checked=$(basename "$mark" .ok)
    git diff --quiet "$checked" HEAD -- . ':!docs' ':!*.md' 2>/dev/null && green=$checked
  done
  if [ -n "$green" ]; then ok "all checks green on ${green:0:7}"; else hold "release-checks.sh is not green on this commit"; fi
fi

header "The app since the last release commit"
released=$(git log -1 --format=%H --grep='^release: ')
echo "  $(git log -1 --format='%h %s' "$released")"
work=$(git log --oneline "$released..HEAD" -- lib assets android ios ':!*.md')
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
if [ "$upload" -eq 1 ]; then
  task="release-${version//./-}"
  block=$(awk -v head="### $task" '$0 == head { on = 1; next } /^##/ { on = 0 } on' docs/implementation_plan.md)
  [ -n "$block" ] || hold "the plan has no task $task"
  for done_first in "texts" "pictures" "round"; do
    grep -qE "^ *- \[x\] .*$done_first" <<<"$block" || hold "$task: \"$done_first\" is not ticked"
  done

  header "Store pictures"
  count=$({ find build/store_pictures -name '[0-9]*.png' 2>/dev/null || true; } | wc -l | tr -d ' ')
  if [ "$count" -ne 42 ]; then
    hold "$count of 42 pictures are drawn"
  else
    oldest=$(find build/store_pictures -name '[0-9]*.png' -print0 | xargs -0 ls -tr | sed -n 1p)
    newer=$(find lib assets test/support/demo_data.dart -type f ! -name '*.md' ! -name '.DS_Store' -newer "$oldest" | sed -n 1p)
    if [ -n "$newer" ]; then hold "the pictures are older than $newer: draw them again"; else ok "42, newer than the app's code"; fi
  fi
fi

header "Google Play"
if play=$(bash scripts/upload-aab-to-play.sh --audit-tracks 2>&1); then
  grep -E '^  (internal|alpha|production) ' <<<"$play" || hold "the tracks of Google Play could not be read"
else
  hold "Google Play did not answer:"; tail -3 <<<"$play" >&2
fi

page=$(curl -fsS --max-time 15 'https://play.google.com/store/apps/details?id=dk.stormstyrken.twelvestepsapp&hl=en' 2>/dev/null \
  | grep -oE '\[\[\["[0-9]+\.[0-9]+\.[0-9]+"\]\]' | head -1 | tr -d '[]"' || true)
echo "  the public page shows ${page:-nothing that could be read}"

header "App Store"
if apple=$(bash scripts/appstore-status.sh 2>&1); then
  grep -E '^version |build attached' <<<"$apple" | head -4 || hold "the versions at Apple could not be read"
  # Apple allows one open version, and one that waits is the owner's to take back.
  if grep -E '^version .*(WAITING_FOR_REVIEW|IN_REVIEW|PENDING_)' <<<"$apple" | grep -qv "^version $version "; then
    warn "another version waits at Apple: ask the owner whether it is replaced"
  fi
else
  hold "Apple did not answer:"; tail -3 <<<"$apple" >&2
fi

echo
if [ "$holds" -gt 0 ]; then err "Held by $holds. Finish each one first; none of them is left for later."; exit 1; fi
ok "Nothing holds $version ($build)."
