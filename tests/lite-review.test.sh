# lite has no approver. One passing reviewer-code review, and reviewer-security
# when SURFACES names security, takes the issue to box 6 Deliver with no
# decision.md. The same files in standard still wait for the approver.
. "$(dirname "$0")/lib.sh"

fixture
TM='"taskManagement": { "provider": "local", "issuesDir": ".bloop/issues" }'
mode() { printf '{ "mode": "%s", %s }\n' "$1" "$TM" > .bloop/config.json; }
ID=2026-01-01-work
I=.bloop/issues/$ID
mkdir -p "$I/review/round-1"
intake() { printf 'DECISION: ACCEPT\nTYPE: feat\nRISK: high\nSURFACES: %s\nRESCOPED: no\n' "$1" > "$I/intake.md"; }
intake none
printf 'CONFIRMED: yes\n\n# Work\n' > "$I/restate.md"
printf 'REVIEWER: none\nMODEL: default\nAPPROVED: yes\n\n# Work\n\n## Context\n\nnothing cited\n' > "$I/spec.md"
printf 'STATUS: READY\n\n# Build\n' > "$I/build.md"
lens() { printf 'VERDICT: %s\n\n## What I did not cover\n\n- nothing\n' "$2" > "$I/review/round-1/review-$1.md"; }
lens code PASS

field() { "$BIN/job" "$ID" | sed -n "s/^      \"$1\": \"*\([^\",]*\)\"*,*\$/\1/p"; }
expect() { [ "$(field state)" = "$1" ] || fail "$2: state is $(field state), want $1"; }
# The first refusal bin/ship gives: past the decision check, it stops at the missing worktree
ship() { "$BIN/ship" "$ID" 2>&1 >/dev/null | head -1; }

mode lite
expect approved 'lite, reviewer-code passed'
[ "$(field skill)" = deliver ] || fail "lite: skill is $(field skill), not deliver"
[ ! -f "$I/decision.md" ] || fail 'the fixture grew a decision.md'
ship | grep -q 'no worktree' || fail "lite: bin/ship refused before the worktree check: $(ship)"

mode standard
expect reviewing 'standard, the same files'
ship | grep -q 'does not approve' || fail "standard: bin/ship did not refuse for the missing decision.md: $(ship)"

# Work on auth or money also needs reviewer-security in lite
mode lite; intake 'ui, security'
expect reviewing 'lite, security surface with only reviewer-code'
ship | grep -q 'has not passed' || fail "lite: bin/ship did not refuse a review missing reviewer-security: $(ship)"
lens security PASS
expect approved 'lite, both lenses passed'

# A lens asking for changes still sends it back to box 4 Build
lens security CHANGES
expect changes-requested 'lite, reviewer-security asked for changes'
exit 0
