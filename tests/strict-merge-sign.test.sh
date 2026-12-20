# In strict every merge carries a person's signature. bin/ship refuses an
# APPROVE nobody signed, so a yes in chat cannot merge even with the allow rule.
# standard still merges an unsigned APPROVE.
. "$(dirname "$0")/lib.sh"

fixture
TM='"taskManagement": { "provider": "local", "issuesDir": ".bloop/issues" }'
mode() { printf '{ "mode": "%s", %s }\n' "$1" "$TM" > .bloop/config.json; }
ID=2026-01-01-work
I=.bloop/issues/$ID
mkdir -p "$I"
printf 'DECISION: ACCEPT\nTYPE: feat\nRISK: low\nSURFACES: none\nRESCOPED: no\n' > "$I/intake.md"
decision() { printf 'APPROVE\nAPPROVED-BY: %s\n\n# Decision\n' "$1" > "$I/decision.md"; }
# The first refusal bin/ship gives. Past the decision check, it stops at the missing worktree
ship() { "$BIN/ship" "$ID" --merge 2>&1 >/dev/null | head -1; }

mode strict
decision none
ship | grep -q 'mode strict, and nobody has signed' || fail "strict: bin/ship did not refuse an unsigned APPROVE: $(ship)"
decision Chai
ship | grep -q 'no worktree' || fail "strict: bin/ship refused a signed APPROVE before the worktree check: $(ship)"

mode standard
decision none
ship | grep -q 'no worktree' || fail "standard: bin/ship refused an unsigned APPROVE before the worktree check: $(ship)"

has "$CLAUDE_PLUGIN_ROOT/skills/deliver/SKILL.md" '| The mode is `strict` | Do not ask for a yes in chat.'
lacks "$CLAUDE_PLUGIN_ROOT/references/modes.md" '| A person, the same way |'
exit 0
