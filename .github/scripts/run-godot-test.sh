#!/usr/bin/env bash
# Godot can report script errors while returning exit code zero.
set -euo pipefail
if (( $# < 3 )); then
  echo 'Usage: run-godot-test.sh LOG EXPECTED_MARKER COMMAND [ARGS...]' >&2
  exit 2
fi
log=$1
marker=$2
shift 2
mkdir -p "$(dirname "$log")"
"$@" 2>&1 | tee "$log"
if grep -E 'SCRIPT ERROR:|Parse Error:|Compile Error:|Assertion failed|Failed to load script' "$log"; then
  echo "FAIL: Godot script error in $log" >&2
  exit 1
fi
if ! grep -Fq -- "$marker" "$log"; then
  echo "FAIL: missing completion marker: $marker" >&2
  exit 1
fi
