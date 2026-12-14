#!/usr/bin/env bash
# Plays matches with computer test players, every size at once. Usage: tools/balance/play.sh 60 [--set=rule:value ...]
cd "$(dirname "$0")/../.." || exit 1
. tools/godot_env.sh
matches="${1:-60}"; shift
for size in 2 3 4 5 6; do
  "$GODOT" --headless --path . --script res://tools/balance/play_matches.gd -- --matches="$matches" --players=$size "$@" 2>&1 \
    | grep -E '^\| [0-9P]' > "build/balance-$size.txt" &
done
wait
head -n 1 build/balance-2.txt
tail -qn 1 build/balance-{2,3,4,5,6}.txt
