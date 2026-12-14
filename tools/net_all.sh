#!/usr/bin/env bash
# Every network scenario, then the rough-connection ones. Takes about 12 minutes.
cd "$(dirname "$0")/.." || exit 1
failed=0
run() { tools/net_test.sh "$@" | tail -n 1; [ "${PIPESTATUS[0]}" -eq 0 ] || failed=1; }
run fetch_and_rob 2
run every_card 2
run duel 2
run rejoin 2
run host_leaves 2
run play_again 2
run full_match 3
run chaos 5
run fetch_and_rob 2 average
run duel 2 bad
run full_match 2 average
run chaos 5 terrible
[ "$failed" -eq 0 ] && echo "NETWORK TESTS: ALL PASSED" || echo "NETWORK TESTS: SOMETHING FAILED (logs in build/net)"
exit $failed
