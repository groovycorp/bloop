# /bloop:sign <id> go signs a standard issue's brief once: the restate, the plan,
# and a grant for exactly the protected paths the brief lists. The protect-paths
# hook then passes a listed path in the issue's worktree and still refuses any
# other. --all go signs only the issues bin/job holds at awaiting-go.
. "$(dirname "$0")/lib.sh"

fixture
printf '{ "mode": "standard", "taskManagement": { "provider": "local", "issuesDir": ".bloop/issues" } }\n' > .bloop/config.json
git commit -q --allow-empty -m init
HOOK="$CLAUDE_PLUGIN_ROOT/templates/hooks/protect-paths.sh"

# issue <id> [brief]: an accepted standard issue, with its plan and, given a
# brief body, a brief.md holding it under ## Protected paths to be written
issue() {
  I=.bloop/issues/$1; mkdir -p "$I"
  printf 'DECISION: ACCEPT\nTYPE: feat\nRISK: medium\nSURFACES: none\nRESCOPED: no\n' > "$I/intake.md"
  printf 'CONFIRMED: no\n\n# %s\n' "$1" > "$I/restate.md"
  [ $# -ge 2 ] || return 0
  printf 'REVIEWER: none\nMODEL: default\nAPPROVED: no\n\n# %s\n\n## Context\n\nnothing cited\n' "$1" > "$I/spec.md"
  printf 'RISK: medium\n\n# %s\n\n## Protected paths to be written\n\n%s\n\n## Contracts affected\n\n- `not/a/grant.yaml`\n' "$1" "$2" > "$I/brief.md"
}
state() { "$BIN/job" "$1" | sed -n 's/^      "state": "\([^"]*\)",$/\1/p'; }
# hook <id> <path>: the hook's exit code for a Write to <path> in that issue's worktree
hook() {
  printf '{"tool_name":"Write","tool_input":{"file_path":"%s/.worktrees/%s/%s"}}' "$FIX" "$1" "$2" | sh "$HOOK" 2>/dev/null
}

A=2026-01-01-api
issue $A '- `openapi.yaml`'
git worktree add -q ".worktrees/$A" -b "feat/$A"
[ "$(state $A)" = awaiting-go ] || fail "the brief is not waiting: $(state $A)"
hook $A openapi.yaml; [ $? = 2 ] || fail 'before go, the hook passed openapi.yaml'

"$BIN/sign" $A go >/dev/null || fail "bin/sign $A go exited $?"
has .bloop/issues/$A/restate.md 'CONFIRMED: yes'
has .bloop/issues/$A/restate.md 'CONFIRMED-BY: test'
has .bloop/issues/$A/spec.md 'APPROVED: yes'
has .bloop/issues/$A/spec.md 'APPROVED-BY: test'
has .bloop/issues/$A/signatures.md ' · go · brief.md '
[ "$(state $A)" = planned ] || fail "after go the issue is at $(state $A), not planned"
# Exactly the listed path, never a backticked path from another section
[ "$(cut -f1,2 .bloop/grants.tsv)" = "openapi.yaml	$A" ] || fail "grants.tsv is not one row for openapi.yaml: $(cat .bloop/grants.tsv)"
hook $A openapi.yaml; [ $? = 0 ] || fail 'after go, the hook refused openapi.yaml, which the brief lists'
hook $A db/migrations/0001.sql; [ $? = 2 ] || fail 'after go, the hook passed a migration the brief never listed'

# Signed once, there is nothing left to sign
if "$BIN/sign" $A go 2>/dev/null; then fail 'a second go signed again'; fi

# A brief still holding the template placeholder signs nothing at all
P=2026-01-02-placeholder
issue $P '- `<path or pattern, relative to the repo root>`'
if "$BIN/sign" $P go 2>/dev/null; then fail 'go signed a brief holding the placeholder'; fi
has .bloop/issues/$P/restate.md 'CONFIRMED: no'
lacks .bloop/grants.tsv "$P"
rm -rf .bloop/issues/$P

# --all: only the briefs that wait. A pattern reaches the grant unexpanded
B=2026-01-03-migration
C=2026-01-04-unplanned
issue $B '- `db/migrations/*`'
issue $C
mkdir -p db/migrations && : > db/migrations/0001.sql
"$BIN/sign" --all go >/dev/null || fail "bin/sign --all go exited $?"
[ "$(state $B)" = planned ] || fail "--all did not sign $B: $(state $B)"
[ "$(state $C)" = awaiting-plan ] || fail "--all touched $C, which waits on no brief: $(state $C)"
has .bloop/issues/$C/restate.md 'CONFIRMED: no'
[ ! -f .bloop/issues/$C/signatures.md ] || fail "--all wrote a signature into $C"
grep -q "^db/migrations/\*	$B	" .bloop/grants.tsv || fail "--all did not grant db/migrations/* to $B: $(cat .bloop/grants.tsv)"
[ "$(grep -c "	$A	" .bloop/grants.tsv)" = 1 ] || fail "--all signed $A a second time"

# Neither kind is for a mode, nor --all for any other kind
if "$BIN/sign" --all plan 2>/dev/null; then fail '--all took plan'; fi
issue 2026-01-05-mode '- `openapi.yaml`'
if "$BIN/sign" 2026-01-05-mode go --as lite 2>/dev/null; then fail 'go took --as lite'; fi
exit 0
