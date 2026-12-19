#!/bin/sh
# bloop · tests/run.sh
#
# Runs every tests/*.test.sh and prints pass or fail for each. A failing test
# also prints its output. Exits 1 when any test fails.
#
#   sh tests/run.sh              every test
#   sh tests/run.sh upstream     only the tests whose file name contains "upstream"
#
# Each test is a POSIX sh script that exits 0 on pass. It builds its own fixture
# in a fresh temp dir and finds the plugin through CLAUDE_PLUGIN_ROOT.
set -u

TESTS=$(cd "$(dirname "$0")" && pwd)
CLAUDE_PLUGIN_ROOT=$(dirname "$TESTS")
export CLAUDE_PLUGIN_ROOT

PASS=0; FAIL=0
for t in "$TESTS"/*.test.sh; do
  [ -f "$t" ] || continue
  name=$(basename "$t" .test.sh)
  case "$name" in *"${1:-}"*) ;; *) continue ;; esac
  if out=$(sh "$t" 2>&1); then
    printf 'pass  %s\n' "$name"; PASS=$((PASS + 1))
  else
    printf 'FAIL  %s\n' "$name"; FAIL=$((FAIL + 1))
    printf '%s\n' "$out" | sed 's/^/      /'
  fi
done

printf '%s passed, %s failed\n' "$PASS" "$FAIL"
[ "$FAIL" = 0 ]
