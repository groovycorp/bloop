# bloop · tests/lib.sh
#
# Sourced by tests/*.test.sh. Not a test itself.
#
#   fixture         cd into a fresh git repo with a local .bloop/config.json.
#                   It is removed when the test exits
#   fail <message>  print the message and exit 1
#   skip <reason>   print SKIP and the reason, then exit 77. run.sh shows it
#                   on every run, so a missing tool never passes in silence
#   has <file> <text> / lacks <file> <text>   fixed-string checks on a file
set -u

: "${CLAUDE_PLUGIN_ROOT:=$(cd "$(dirname "$0")/.." && pwd)}"
export CLAUDE_PLUGIN_ROOT
BIN="$CLAUDE_PLUGIN_ROOT/bin"

fail() { printf 'not ok: %s\n' "$*"; exit 1; }
skip() { printf 'SKIP: %s\n' "$*"; exit 77; }
has() { grep -qF -- "$2" "$1" || fail "$1 does not contain: $2"; }
lacks() { ! grep -qF -- "$2" "$1" || fail "$1 should not contain: $2"; }

fixture() {
  FIX=$(mktemp -d 2>/dev/null || mktemp -d -t bloop-test)
  FIX=$(cd "$FIX" && pwd -P)
  trap 'rm -rf "$FIX"' EXIT
  cd "$FIX" || exit 1
  git init -q
  git config user.email test@example.com
  git config user.name test
  mkdir -p .bloop
  printf '{\n  "taskManagement": { "provider": "local", "issuesDir": ".bloop/issues" }\n}\n' > .bloop/config.json
}
