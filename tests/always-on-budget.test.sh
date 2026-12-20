# What every session pays for bloop: the name and description of each skill and
# agent, loaded whether bloop runs or not. claude plugin details measured
# 12,170 characters at 3,108 tokens before phase 7, and 3,982 at 1,037 after,
# which fits 4 characters a token plus about 1.3 tokens a component. The budget
# is 1,200 tokens, counted here as (characters + 8 per component) / 4, so 2
# tokens a component, rounded up. Internal steps live in references/ of the
# skill that reads them, never as skills of their own.
. "$(dirname "$0")/lib.sh"

R="$CLAUDE_PLUGIN_ROOT"
BUDGET=1200

# The name and description of one file's frontmatter, as one line
field() {
  awk 'NR == 1 && /^---$/ { f = 1; next } f && /^---$/ { exit }
       f && /^(name|description):/ { sub(/^(name|description):[ ]*/, ""); printf "%s", $0 }' "$1"
}

CHARS=0
N=0
for f in "$R"/skills/*/SKILL.md "$R"/agents/*.md; do
  grep -q '^description: ..' "$f" || fail "$f has no description"
  c=$(field "$f" | wc -c | tr -d ' ')
  CHARS=$((CHARS + c))
  N=$((N + 1))
done
TOKENS=$(( (CHARS + 8 * N) / 4 ))
printf 'always-on: %s characters in %s skills and agents, about %s tokens of %s\n' "$CHARS" "$N" "$TOKENS" "$BUDGET"
[ "$TOKENS" -lt "$BUDGET" ] || fail "always-on is about $TOKENS tokens, over the budget of $BUDGET"

# The seven internal steps are reference files, not skills
for s in write-spec slice-plan plan-route prototyping external-contract write-check evidence-pack; do
  [ -e "$R/skills/$s" ] && fail "skills/$s is still a skill"
done
for s in plan-route write-spec prototyping external-contract slice-plan; do
  F="$R/skills/plan/references/$s.md"
  [ -f "$F" ] || fail "skills/plan/references/$s.md is missing"
  head -1 "$F" | grep -q '^---$' && fail "$F still has frontmatter"
  has "$R/skills/plan/SKILL.md" "Read \`\${CLAUDE_PLUGIN_ROOT}/skills/plan/references/$s.md\`"
done
for s in write-check evidence-pack; do
  F="$R/skills/build/references/$s.md"
  [ -f "$F" ] || fail "skills/build/references/$s.md is missing"
  head -1 "$F" | grep -q '^---$' && fail "$F still has frontmatter"
  has "$R/skills/build/SKILL.md" "\${CLAUDE_PLUGIN_ROOT}/skills/build/references/$s.md"
done

# Nothing calls them as skills any more
LEFT=$(git -C "$R" grep -n -E '(Call|call|calls|Called by|Have) `(write-spec|slice-plan|plan-route|prototyping|external-contract|write-check|evidence-pack)`' \
  -- . ':!PLAN-overhaul.md' 2>/dev/null || :)
[ -z "$LEFT" ] || fail "an internal step is still called as a skill: $LEFT"

# A description is one YAML line with no ': ', which would end the scalar
LEFT=$(git -C "$R" grep -n -E '^description: .*: ' -- skills agents 2>/dev/null || :)
[ -z "$LEFT" ] || fail "a description holds ': ': $LEFT"
exit 0
