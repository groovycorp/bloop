# bin/job holds a standard issue once, at awaiting-go on brief.md, and never at
# its restate. strict waits on the restate and on every plan, RISK: low
# included. lite waits on neither, because /bloop:auto answers both there.
. "$(dirname "$0")/lib.sh"

fixture
TM='"taskManagement": { "provider": "local", "issuesDir": ".bloop/issues" }'
mode() { printf '{ "mode": "%s", %s }\n' "$1" "$TM" > .bloop/config.json; }
ID=2026-01-01-work
I=.bloop/issues/$ID
mkdir -p "$I"
printf 'DECISION: ACCEPT\nTYPE: feat\nRISK: low\nSURFACES: none\nRESCOPED: no\n' > "$I/intake.md"
printf 'CONFIRMED: no\n\n# Work\n' > "$I/restate.md"
spec() { printf 'REVIEWER: none\nMODEL: default\nAPPROVED: %s\n\n# Work\n\n## Context\n\nnothing cited\n\n## Slices\n\n| # | slice | check | status |\n| --- | --- | --- | --- |\n| 1 | a | b | todo |\n' "$1" > "$I/spec.md"; }

# field <name>: one field of the issue's JSON, quotes off
field() { "$BIN/job" "$ID" | sed -n "s/^      \"$1\": \"*\([^\",]*\)\"*,*\$/\1/p"; }
expect() {
  [ "$(field state)" = "$1" ] || fail "mode $M: state is $(field state), want $1"
  [ "$(field skill)" = "$2" ] || fail "mode $M, $1: skill is $(field skill), want $2"
  [ "$(field column)" = "$3" ] || fail "mode $M, $1: column is $(field column), want $3"
  if [ "$3" = 0-waiting ]; then
    [ -z "$("$BIN/job" --next)" ] || fail "mode $M, $1: --next picked an issue that waits on a person"
  else
    [ "$("$BIN/job" --next)" = "$ID" ] || fail "mode $M, $1: --next did not pick the issue"
  fi
}

# standard: the restate does not stop, plan runs, and the run stops at the brief
M=standard; mode $M
expect awaiting-plan plan 3-plan
spec no
expect awaiting-brief plan 3-plan
cp "$CLAUDE_PLUGIN_ROOT/templates/brief.md" "$I/brief.md"
expect awaiting-go null 0-waiting
"$BIN/job" "$ID" | grep -qF "/bloop:sign $ID go" || fail "standard: next does not name /bloop:sign $ID go"
"$BIN/job" --brief | grep -q 'waiting on a human 1 ' || fail "standard: --brief does not count the brief as waiting: $("$BIN/job" --brief)"
# signed both ways, it is planned
sed -i.bak 's/^CONFIRMED: no/CONFIRMED: yes/' "$I/restate.md"; sed -i.bak 's/^APPROVED: no/APPROVED: yes/' "$I/spec.md"
expect planned build 4-build

# strict: the restate waits, then the plan waits even at RISK: low
M=strict; mode $M
sed -i.bak 's/^CONFIRMED: yes/CONFIRMED: no/' "$I/restate.md"; spec no
expect awaiting-human restate 0-waiting
sed -i.bak 's/^CONFIRMED: no/CONFIRMED: yes/' "$I/restate.md"
expect awaiting-approval plan 0-waiting
"$BIN/job" "$ID" | grep -qF "/bloop:sign $ID plan" || fail "strict: next does not name /bloop:sign $ID plan"
"$BIN/job" "$ID" | grep -q 'self-approves' && fail 'strict: next still says a low-risk plan approves itself'

# lite: neither waits, /bloop:auto runs the skill that answers it
M=lite; mode $M
sed -i.bak 's/^CONFIRMED: yes/CONFIRMED: no/' "$I/restate.md"
expect awaiting-human restate 2-intake
sed -i.bak 's/^CONFIRMED: no/CONFIRMED: yes/' "$I/restate.md"
expect awaiting-approval plan 3-plan
exit 0
