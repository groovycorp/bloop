# A problem whose fix is in the plugin lands in .bloop/upstream/, never in
# .bloop/issues/, and retro, debug and watch all ask where the fix lives.
. "$(dirname "$0")/lib.sh"

# The three skills ask the question and name the path and the script
for s in retro debug watch; do
  f="$CLAUDE_PLUGIN_ROOT/skills/$s/SKILL.md"
  grep -qiF 'does the fix live in this repo, or in the bloop plugin?' "$f" || fail "$s does not ask where the fix lives"
  has "$f" '.bloop/upstream/<id>.md'
  has "$f" 'bin/upstream'
  has "$f" 'references/upstream.md'
done
[ -f "$CLAUDE_PLUGIN_ROOT/templates/upstream.md" ] || fail 'templates/upstream.md is missing'

fixture
TODAY=$(date +%Y-%m-%d)
mkdir -p .bloop/issues/2026-01-01-live-candles
printf 'FR: FR-1\nKIND: request\nGOAL: none\n\n# Live candles\n' > .bloop/issues/2026-01-01-live-candles/issue.md

# A retro routing a plugin problem
OUT=$("$BIN/upstream" review-verdict-word) || fail "bin/upstream exited $?"
F=".bloop/upstream/$TODAY-review-verdict-word.md"
[ "$OUT" = "$FIX/$F" ] || fail "bin/upstream printed '$OUT', expected '$FIX/$F'"
[ -f "$F" ] || fail "$F was not written"
[ ! -e ".bloop/issues/$TODAY-review-verdict-word" ] || fail 'an issue folder was opened for a plugin problem'
[ "$(find .bloop/issues -mindepth 1 -maxdepth 1 | wc -l | tr -d ' ')" = 1 ] || fail '.bloop/issues/ gained an entry'
for line in 'PLUGIN-FILE:' 'FOUND-BY:' 'SENT: no' '## What was seen' '## Evidence' '## Where it lives in the plugin' '## Suggested fix (not decided)'; do
  has "$F" "$line"
done

# The same problem twice is one file
if "$BIN/upstream" review-verdict-word >/dev/null 2>&1; then fail 'a second file with the same id was allowed'; fi

# A slug that is not a branch-safe name is refused
"$BIN/upstream" 'Bad Slug' >/dev/null 2>&1; [ $? = 64 ] || fail 'a bad slug was not refused with 64'

# From inside a worktree it still writes to the main checkout
git add -A >/dev/null && git commit -qm fixture
git worktree add -q .worktrees/x >/dev/null 2>&1 || fail 'could not add a worktree'
(cd .worktrees/x && "$BIN/upstream" from-worktree >/dev/null) || fail 'bin/upstream failed in a worktree'
[ -f ".bloop/upstream/$TODAY-from-worktree.md" ] || fail 'the file was not written to the main checkout'
[ ! -e ".worktrees/x/.bloop/upstream/$TODAY-from-worktree.md" ] || fail 'the file was written into the worktree'

# A retro whose repeated problem went upstream still closes: the row carries upstream/<id>
D=.bloop/issues/2026-01-01-live-candles
printf 'DECISION: ACCEPT\nRISK: low\n' > "$D/intake.md"
printf 'CONFIRMED: yes\n\n# Live candles\n' > "$D/restate.md"
printf 'APPROVED: yes\nREVIEWER: code\n\n## Context\n\n## Slices\n\n| # | slice | check |\n| --- | --- | --- |\n| 1 | a | b |\n' > "$D/spec.md"
printf 'STATUS: READY\n\n| # | commit |\n| --- | --- |\n| 1 | abcdef1 |\n' > "$D/build.md"
mkdir -p "$D/review/round-1"; printf 'VERDICT: PASS\n' > "$D/review/round-1/review-code.md"
printf 'APPROVE\n' > "$D/decision.md"
printf 'STATUS: HEALTHY\nMERGE: abcdef1\nDEPLOYED-AT: 2026-01-02\n' > "$D/deliver.md"
printf 'REPEATS: 1\n\n| problem | times seen | fixed at which rung | what was added |\n| --- | --- | --- | --- |\n| verdict word read as a pass | 2 | skill | upstream/%s-review-verdict-word |\n' "$TODAY" > "$D/retro.md"
"$BIN/job" 2026-01-01-live-candles | grep -q '"state": "done"' || fail "a retro row with an upstream id did not close the issue: $("$BIN/job" 2026-01-01-live-candles | grep '"state"\|"next"')"
exit 0
