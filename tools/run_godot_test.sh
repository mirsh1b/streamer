#!/usr/bin/env bash
set -euo pipefail

if (( $# < 3 )); then
  echo "usage: run_godot_test.sh <timeout-seconds> <log-file> <command> [args...]" >&2
  exit 64
fi

limit="$1"
log="$2"
shift 2
if ! [[ "$limit" =~ ^[0-9]+$ ]] || (( limit < 1 )); then
  echo "timeout must be a positive integer number of seconds" >&2
  exit 64
fi

mkdir -p "$(dirname "$log")"
: > "$log"
error_pattern='SCRIPT ERROR:|Parse Error:|Compile Error:|Assertion failed|Failed to load script'

# Godot assert failures can leave a SceneTree alive until the old outer
# timeout. Watch the log and stop the process as soon as the first error lands.
timeout --signal=TERM --kill-after=5s "${limit}s" "$@" >"$log" 2>&1 &
runner=$!
while kill -0 "$runner" 2>/dev/null; do
  if grep -Eq "$error_pattern" "$log"; then
    kill -TERM "$runner" 2>/dev/null || true
    wait "$runner" 2>/dev/null || true
    cat "$log"
    echo "FAIL: Godot emitted a script, parse, compile or assertion error." >&2
    exit 1
  fi
  sleep 1
done

status=0
wait "$runner" || status=$?
cat "$log"
if (( status == 124 )); then
  echo "FAIL: Godot test exceeded ${limit}s: $*" >&2
  exit 124
fi
if (( status != 0 )); then
  exit "$status"
fi
if grep -Eq "$error_pattern" "$log"; then
  exit 1
fi
