#!/usr/bin/env bash
# Runs one network scenario: a host and N clients on this computer, then checks their logs
# for errors and desyncs. Usage: tools/net_test.sh <scenario> <clients> [lag preset]
cd "$(dirname "$0")/.." || exit 1
. tools/godot_env.sh
scenario="$1"; clients="${2:-1}"; lag="${3:-off}"
port="${PORT:-$((24600 + RANDOM % 900))}"
logs="build/net/$scenario-$clients-$lag"
rm -rf "$logs"; mkdir -p "$logs"
args=(--net-test="$scenario" --clients="$clients" --port="$port" --lag="$lag")
timeout 420 "$GODOT" --headless --path . -- "${args[@]}" --role=host >"$logs/host.log" 2>&1 &
pids=($!)
for i in $(seq 1 "$clients"); do
  timeout 420 "$GODOT" --headless --path . -- "${args[@]}" --role=client --index="$i" >"$logs/client$i.log" 2>&1 &
  pids+=($!)
done
status=0
for pid in "${pids[@]}"; do wait "$pid" || status=1; done
PY="$(command -v python3 || command -v python)"
"$PY" tools/checks/net_logs.py "$logs" || status=1
echo "== $scenario clients=$clients lag=$lag: $([ $status -eq 0 ] && echo PASS || echo FAIL)"
exit $status
