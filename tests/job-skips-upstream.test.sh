# bin/job lists, counts and runs only .bloop/issues/. A plugin problem in
# .bloop/upstream/ is never an issue of this project.
. "$(dirname "$0")/lib.sh"

fixture
mkdir -p .bloop/issues/2026-01-01-real-work .bloop/upstream
printf 'FR: FR-1\nKIND: request\nGOAL: none\n\n# Real work\n' > .bloop/issues/2026-01-01-real-work/issue.md
cp "$CLAUDE_PLUGIN_ROOT/templates/upstream.md" .bloop/upstream/2026-01-02-plugin-bug.md

JSON=$("$BIN/job") || fail "bin/job exited $?"
IDS=$(printf '%s\n' "$JSON" | sed -n 's/^      "id": "\(.*\)",$/\1/p')
[ "$IDS" = 2026-01-01-real-work ] || fail "bin/job listed '$IDS', expected only 2026-01-01-real-work"
printf '%s' "$JSON" | grep -q '"total": 1,' || fail "counts are not total 1: $(printf '%s' "$JSON" | grep '"counts"')"
"$BIN/job" --brief | grep -q '^bloop: 1 issues' || fail "--brief: $("$BIN/job" --brief)"
[ "$("$BIN/job" --next)" = 2026-01-01-real-work ] || fail "--next did not name the real issue"
"$BIN/job" --board >/dev/null
[ -z "$(find .bloop/board -name '*plugin-bug*')" ] || fail 'the board shows the upstream file'

# Asking for the upstream id by name says where it is, and is not an issue
if ERR=$("$BIN/job" 2026-01-02-plugin-bug 2>&1); then fail 'bin/job <upstream-id> returned an issue'; fi
printf '%s' "$ERR" | grep -q 'plugin problem in .bloop/upstream/' || fail "unexpected message: $ERR"
if "$BIN/job" --dir 2026-01-02-plugin-bug >/dev/null 2>&1; then fail '--dir found the upstream id'; fi

# An upstream entry shaped like an issue folder is still never listed, even
# when issuesDir is set to .bloop itself
mkdir -p .bloop/upstream/2026-01-03-folder-shaped
printf 'FR: none\n' > .bloop/upstream/2026-01-03-folder-shaped/issue.md
printf '{\n  "taskManagement": { "provider": "local", "issuesDir": ".bloop" }\n}\n' > .bloop/config.json
IDS=$("$BIN/job" | sed -n 's/^      "id": "\(.*\)",$/\1/p')
printf '%s\n' "$IDS" | grep -qx upstream && fail "with issuesDir .bloop, the upstream folder was listed: $IDS"
printf '%s\n' "$IDS" | grep -q 'plugin-bug\|folder-shaped' && fail "an upstream entry was listed: $IDS"
if "$BIN/job" upstream >/dev/null 2>&1; then fail 'bin/job upstream returned the folder as an issue'; fi
exit 0
