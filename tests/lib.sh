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
#   cli_setup       for the npm installer: skips without node, makes $WORK with
#                   a claude stub that logs each call to $WORK/claude.log and
#                   lists the installs in $WORK/installs.json, and defines
#                   bloop <args>, cli/bloop.mjs run outside Claude Code with
#                   HOME at $WORK/home and BLOOP_PLUGIN_ROOT at $PLUGIN,
#                   json <file> <js path>, one value of a JSON file as JSON,
#                   and repo, which cds into a fresh git repo at $WORK/repo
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

cli_setup() {
  command -v node >/dev/null 2>&1 || skip 'node is not installed, so the npm installer cannot run'
  CLI="$CLAUDE_PLUGIN_ROOT/cli/bloop.mjs"
  WORK=$(mktemp -d 2>/dev/null || mktemp -d -t bloop-test)
  WORK=$(cd "$WORK" && pwd -P)
  trap 'rm -rf "$WORK"' EXIT
  mkdir -p "$WORK/home"
  printf '[]\n' > "$WORK/installs.json"
  cat > "$WORK/claude" <<EOF
#!/bin/sh
printf '%s\n' "\$*" >> "$WORK/claude.log"
[ "\$*" = 'plugin list --json' ] && cat "$WORK/installs.json"
exit 0
EOF
  chmod +x "$WORK/claude"
  mkdir -p "$WORK/bin"
  ln -s "$WORK/claude" "$WORK/bin/claude"
}
# The stub is first on PATH too, so the plugin's own bin/doctor asks it, not a real claude
bloop() { env -u CLAUDECODE PATH="$WORK/bin:$PATH" BLOOP_PLUGIN_ROOT="${PLUGIN:-}" HOME="$WORK/home" BLOOP_CLAUDE="$WORK/claude" node "$CLI" "$@" < /dev/null; }
json() { node -e 'const v = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8")); const r = eval("v" + process.argv[2]); console.log(r === undefined ? "" : JSON.stringify(r))' "$@"; }
repo() { rm -rf "$WORK/repo"; mkdir "$WORK/repo"; cd "$WORK/repo" || exit 1; git init -q; }
