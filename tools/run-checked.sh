#!/usr/bin/env bash
# Run a command and fail if it exits non-zero or prints a Godot error.
# Godot can keep running (and exit 0) after script errors, so the output is checked too.
#
#   tools/run-checked.sh godot --headless --path . res://tests/smoke_test.tscn
set -uo pipefail

log="$(mktemp)"
trap 'rm -f "$log"' EXIT

"$@" 2>&1 | tee "$log"
status=${PIPESTATUS[0]}

if ((status != 0)); then
  echo "FAILED: exit status $status" >&2
  exit "$status"
fi
if grep -q "ERROR:" "$log"; then
  echo "FAILED: Godot reported errors (see above)" >&2
  exit 1
fi
