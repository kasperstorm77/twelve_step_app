#!/usr/bin/env bash
# release-checks.sh — every check a release needs, on one commit.
#
# The analyzer, all tests, the documents, and the exchange with Emotional
# Sobriety. Green, it marks the commit in build/release-checks/, and
# release-preflight.sh --upload asks for that mark. It takes about two minutes.
#
# Usage: bash scripts/release-checks.sh
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/lib/common.sh
case "${1:-}" in "") ;; -h|--help) usage; exit 0 ;; *) err "unknown flag: $1"; exit 2 ;; esac

[ -z "$(git status --porcelain)" ] || { err "Not committed yet: a mark on this commit would say too much."; git status -s; exit 1; }
commit=$(git rev-parse HEAD)
logs=build/release-checks
mkdir -p "$logs"
rm -f "$logs/$commit.ok"

failed=0
# Three parts of the tests at once take about a third of the time of one run.
wait_for() { # $1 = name, $2 = process
  if wait "$2"; then ok "$1"; else err "$1: see $logs/$1.log"; tail -5 "$logs/$1.log" >&2; failed=1; fi
}

header "Analyzer and documents"
flutter analyze > "$logs/analyzer.log" 2>&1 & analyzer=$!
python3 scripts/check-docs.py > "$logs/documents.log" 2>&1 & documents=$!
wait_for analyzer "$analyzer"; wait_for documents "$documents"

header "Tests"
flutter test --total-shards 3 --shard-index 0 --concurrency 3 > "$logs/tests-1.log" 2>&1 & one=$!
flutter test --total-shards 3 --shard-index 1 --concurrency 3 > "$logs/tests-2.log" 2>&1 & two=$!
flutter test --total-shards 3 --shard-index 2 --concurrency 3 > "$logs/tests-3.log" 2>&1 & three=$!
wait_for tests-1 "$one"; wait_for tests-2 "$two"; wait_for tests-3 "$three"

header "Exchange with Emotional Sobriety"
bash scripts/verify-cross-app-recovery.sh > "$logs/exchange.log" 2>&1 & exchange=$!
wait_for exchange "$exchange"

[ "$failed" -eq 0 ] || { err "Not green: nothing is released from this commit."; exit 1; }
[ "$(git rev-parse HEAD)" = "$commit" ] && [ -z "$(git status --porcelain)" ] \
  || { err "The files changed while the checks ran. Run them again."; exit 1; }
touch "$logs/$commit.ok"
ok "Green on ${commit:0:7}"
