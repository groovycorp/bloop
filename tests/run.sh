#!/bin/sh
# bloop · tests/run.sh
#
# Runs every tests/*.test.sh and prints pass, FAIL or SKIP for each. A failing
# or skipped test also prints its output. Exits 1 when any test fails.
#
#   sh tests/run.sh              every test
#   sh tests/run.sh upstream     only the tests whose file name contains "upstream"
#
# Each test is a POSIX sh script that exits 0 on pass, or 77 when a tool it
# needs is missing, which prints as SKIP with the reason. It builds its own
# fixture in a fresh temp dir and finds the plugin through CLAUDE_PLUGIN_ROOT.
set -u

TESTS=$(cd "$(dirname "$0")" && pwd)
CLAUDE_PLUGIN_ROOT=$(dirname "$TESTS")
export CLAUDE_PLUGIN_ROOT

PASS=0; FAIL=0; SKIP=0
for t in "$TESTS"/*.test.sh; do
  [ -f "$t" ] || continue
  name=$(basename "$t" .test.sh)
  case "$name" in *"${1:-}"*) ;; *) continue ;; esac
  out=$(sh "$t" 2>&1); code=$?
  if [ "$code" = 0 ]; then
    printf 'pass  %s\n' "$name"; PASS=$((PASS + 1))
  elif [ "$code" = 77 ]; then
    printf 'SKIP  %s\n' "$name"; SKIP=$((SKIP + 1))
    printf '%s\n' "$out" | sed 's/^/      /'
  else
    printf 'FAIL  %s\n' "$name"; FAIL=$((FAIL + 1))
    printf '%s\n' "$out" | sed 's/^/      /'
  fi
done

printf '%s passed, %s failed, %s skipped\n' "$PASS" "$FAIL" "$SKIP"
[ "$FAIL" = 0 ]
