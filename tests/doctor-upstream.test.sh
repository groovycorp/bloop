# bin/doctor --upstream lists .bloop/upstream/ and drafts a GitHub issue for
# groovycorp/bloop from each file not yet sent. It never posts and makes no
# network call. The default run still prints its JSON checks.
. "$(dirname "$0")/lib.sh"

fixture

# Every program that could reach the network is replaced by one that logs the
# call. git still works, through the real binary, for local commands.
REAL_GIT=$(command -v git)
SHIMS="$FIX/.shims"; LOG="$FIX/.calls"; mkdir -p "$SHIMS"; : > "$LOG"
printf '#!/bin/sh\necho "git $*" >> "%s"\nexec "%s" "$@"\n' "$LOG" "$REAL_GIT" > "$SHIMS/git"
for p in gh curl wget nc ssh claude; do
  printf '#!/bin/sh\necho "%s $*" >> "%s"\nexit 1\n' "$p" "$LOG" > "$SHIMS/$p"
done
chmod +x "$SHIMS"/*
PATH="$SHIMS:$PATH"; export PATH
printf '.shims/\n.calls\n' > .git/info/exclude

no_network() {
  grep -E '^(gh|curl|wget|nc|ssh) ' "$LOG" && fail "a network program ran: $(grep -E '^(gh|curl|wget|nc|ssh) ' "$LOG")"
  grep -E '^git (ls-remote|fetch|pull|push|clone|remote update)' "$LOG" && fail 'git reached for the network'
  return 0
}

# No folder yet
OUT=$("$BIN/doctor" --upstream) || fail "exit $? with no upstream folder"
printf '%s' "$OUT" | grep -q 'no plugin problems' || fail "empty case printed: $OUT"

# One unsent, one sent, and a project issue that is none of doctor's business here
mkdir -p .bloop/upstream .bloop/issues/2026-01-01-project-work
printf 'FR: FR-1\nKIND: request\nGOAL: none\n\n# Project work\n' > .bloop/issues/2026-01-01-project-work/issue.md
U=.bloop/upstream/2026-01-02-verdict-word.md
cp "$CLAUDE_PLUGIN_ROOT/templates/upstream.md" "$U"
sed 's|^SENT: no|SENT: https://github.com/groovycorp/bloop/issues/1|; s|^# .*|# Already sent problem|' \
  "$CLAUDE_PLUGIN_ROOT/templates/upstream.md" > .bloop/upstream/2026-01-01-already-sent.md

OUT=$("$BIN/doctor" --upstream) || fail "bin/doctor --upstream exited $?"
printf '%s\n' "$OUT" > "$FIX/.out"
has "$FIX/.out" 'bloop doctor --upstream: 2 plugin problems in .bloop/upstream/, 1 not sent to groovycorp/bloop'
has "$FIX/.out" '2026-01-01-already-sent  sent https://github.com/groovycorp/bloop/issues/1  Already sent problem'
has "$FIX/.out" '2026-01-02-verdict-word  not sent  A reviewer lens can write a verdict word that review reads as a pass'
has "$FIX/.out" "--- draft 1 of 1 · $U"
has "$FIX/.out" 'repo:  groovycorp/bloop'
has "$FIX/.out" 'title: A reviewer lens can write a verdict word that review reads as a pass'
for s in '## What was seen' '## Evidence' '## Where it lives in the plugin' '## Suggested fix (not decided)'; do has "$FIX/.out" "$s"; done
has "$FIX/.out" 'Plugin file: `skills/review/SKILL.md`'
has "$FIX/.out" 'Nothing was posted.'
lacks "$FIX/.out" '--- draft 2'
lacks "$FIX/.out" 'project-work'
# The header lines and the note to the agent stay out of the body
lacks "$FIX/.out" 'FOUND-BY'
lacks "$FIX/.out" 'This file can become a public issue'
no_network

# The default run keeps its JSON shape and counts the unsent one
: > "$LOG"
"$BIN/doctor" --offline > "$FIX/.json" 2>/dev/null
head -1 "$FIX/.json" | grep -qx '\[' || fail 'the default run no longer starts a JSON array'
has "$FIX/.json" '"area":"upstream","id":"unsent","level":"info"'
if command -v python3 >/dev/null 2>&1; then
  python3 -c 'import json,sys; json.load(open(sys.argv[1]))' "$FIX/.json" || fail 'the default run is not valid JSON'
fi
no_network
exit 0
