#!/usr/bin/env bash
# Runs after a file is edited or written (hook input as JSON on stdin).
# Formats the Dart file and analyzes it; exit 2 hands the findings back.
set -uo pipefail

path=$(jq -r '.tool_input.file_path // empty' 2>/dev/null)
case "$path" in
  *.g.dart) exit 0 ;;
  *.dart) ;;
  *) exit 0 ;;
esac
[ -f "$path" ] && command -v dart >/dev/null 2>&1 || exit 0

dart format "$path" >/dev/null 2>&1
if ! findings=$(dart analyze "$path" 2>&1); then
  printf 'dart analyze, %s:\n%s\n' "$path" "$findings" >&2
  exit 2
fi
exit 0
