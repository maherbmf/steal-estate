#!/usr/bin/env bash
# Every network scenario, then the rough-connection ones. Takes about 20 minutes.
cd "$(dirname "$0")/.." || exit 1
failed=0
run() { tools/net_test.sh "$@" | tail -n 1; [ "${PIPESTATUS[0]}" -eq 0 ] || failed=1; }
run connect_and_walk 2
run claim_and_toll 2
run tackle_duel 2
run pickup_contention 2
run disconnect_reconnect 2
run host_leaves 2
run full_match 2
run chaos 5
run claim_and_toll 2 average
run full_match 2 average
run chaos 5 terrible
run every_card 2
run tackle_hitrate 2 bad
run shootout 2
[ "$failed" -eq 0 ] && echo "NETWORK TESTS: ALL PASSED" || echo "NETWORK TESTS: SOMETHING FAILED (logs in build/net)"
exit $failed
