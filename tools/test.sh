#!/usr/bin/env bash
# Checks the project: clean editor import, then all unit and movement tests.
cd "$(dirname "$0")/.." || exit 1
. tools/godot_env.sh
status=0
echo "== Editor import"
import_log="$("$GODOT" --headless --path . --editor --quit 2>&1)"
problems="$(printf '%s\n' "$import_log" | grep -E 'ERROR|WARNING' \
  | grep -vEf <(grep -vE '^\s*(#|$)' tools/allowed_messages.txt; echo '^$'))"
if [ -n "$problems" ]; then echo "$problems"; status=1; else echo "clean"; fi
echo "== Tests"
test_log="$("$GODOT" --headless --fixed-fps 60 --path . --script res://tests/run_all.gd 2>&1)"
[ $? -eq 0 ] || status=1
printf '%s\n' "$test_log" | grep -E '^(PASS|FAIL|TESTS)|ERROR|WARNING'
if printf '%s\n' "$test_log" | grep -qE 'SCRIPT ERROR|^ERROR'; then status=1; fi
[ $status -eq 0 ] && echo "ALL CHECKS PASSED" || echo "CHECKS FAILED"
exit $status
