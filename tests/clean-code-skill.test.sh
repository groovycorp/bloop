# clean-code replaces clean-comment without adding a skill. Its text names both
# halves, the comment half through comment-cleanser and the code half through
# references/clean-code.md, and reports [must] and [should] with a file and a
# line. No reference to clean-comment is left outside the one migration note.
# The fixture diff applies, and the lines expected.md names hold the empty
# catch and the fetch with no timeout.
. "$(dirname "$0")/lib.sh"

R="$CLAUDE_PLUGIN_ROOT"
K="$R/skills/clean-code/SKILL.md"

# 32 was the count before phase 4, and clean-code kept it: a merged skill, not
# an added one. Phase 7 folded autopilot, bypass and brainrot into auto, then
# moved seven internal skills into references/ of plan and build, so 22
N=$(ls "$R"/skills/*/SKILL.md | wc -l | tr -d ' ')
[ "$N" = 22 ] || fail "skills/*/SKILL.md counts $N, not 22"
[ -e "$R/skills/clean-comment" ] && fail "skills/clean-comment is still there"
[ -f "$K" ] || fail "skills/clean-code/SKILL.md is missing"

grep -q '^name: clean-code$' "$K" || fail "the skill is not named clean-code"
has "$K" '## Half 1 · Comments'
has "$K" '## Half 2 · Code'
has "$K" 'comment-cleanser'
has "$K" 'references/comment-rules.md'
has "$K" 'references/clean-code.md'
has "$K" '`[must]`'
has "$K" '`[should]`'
has "$K" 'file and a line'
grep -q '^description:.*comment-cleanser.*\[must\] or \[should\]' "$K" || fail "the description does not name both halves"

# Only the migration note may still say clean-comment
# Tracked files only: ignored local drafts are not part of the plugin.
LEFT=$(git -C "$R" grep -n 'clean-comment' -- . ':!PLAN-overhaul.md' ':!tests/clean-code-skill.test.sh' 2>/dev/null \
  | grep -v 'Formerly `clean-comment`' || :)
[ -z "$LEFT" ] || fail "clean-comment is still referenced: $LEFT"
has "$R/agents/comment-cleanser.md" 'Called by clean-code.'

# The fixture
F="$R/tests/fixtures/clean-code"
fixture
git apply "$F/order.diff" || fail "order.diff does not apply to an empty repo"
sed -n 7p src/order.ts | grep -q 'await fetch(' || fail "line 7 of src/order.ts is not the fetch"
grep -q 'signal' src/order.ts && fail "the fixture fetch already has a signal"
sed -n 14p src/order.ts | grep -q '} catch {}' || fail "line 14 of src/order.ts is not the empty catch"
has "$F/expected.md" '`src/order.ts:7`'
has "$F/expected.md" '`src/order.ts:14`'
