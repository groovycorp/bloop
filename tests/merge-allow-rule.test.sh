# guardrails asks the person whether a yes in chat may run bloop's merge, and
# only on that yes adds one allow rule to .claude/settings.json. The rule in
# every place is the same string, and it matches the merge command exactly as
# deliver writes it.
. "$(dirname "$0")/lib.sh"

R=$CLAUDE_PLUGIN_ROOT
RULE='Bash("$CLAUDE_PLUGIN_ROOT/bin/ship" --merge *)'

# The offer is a question the person answers, and nothing writes the rule without it
has "$R/skills/guardrails/references/menus.md" "**May a person's yes in chat run bloop's merge?**"
has "$R/skills/guardrails/references/menus.md" "$RULE"
has "$R/skills/guardrails/SKILL.md" '`permissions.allow` holds bloop'"'"'s merge rule **only when the person says yes to it**'
has "$R/skills/guardrails/SKILL.md" 'Never write the rule without that yes'
has "$R/skills/guardrails/SKILL.md" "$RULE"
has "$R/skills/init/SKILL.md" 'never write the rule yourself'
has "$R/references/modes.md" "$RULE"
has "$R/skills/deliver/SKILL.md" "$RULE"

# The template holds the rule as JSON, escaped, and says when it goes in
has "$R/templates/claude-settings.json" '"Bash(\"$CLAUDE_PLUGIN_ROOT/bin/ship\" --merge *)"'
has "$R/templates/claude-settings.json" 'only when the person answers yes to the merge question'
if command -v python3 >/dev/null 2>&1; then
  got=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["permissions"]["allow"][0])' "$R/templates/claude-settings.json") \
    || fail 'templates/claude-settings.json is not valid JSON'
  [ "$got" = "$RULE" ] || fail "the template's rule reads as $got"
fi

# deliver no longer says a chat yes cannot run the merge, and writes the command
# the rule matches: everything before the * as written, the issue id after it
lacks "$R/skills/deliver/SKILL.md" 'refuses `--merge` after a chat yes anyway'
CMD=$(sed -n 's/^\("$CLAUDE_PLUGIN_ROOT\/bin\/ship" --merge <issue-id>\)$/\1/p' "$R/skills/deliver/SKILL.md" | head -1)
[ -n "$CMD" ] || fail 'deliver has no code line "$CLAUDE_PLUGIN_ROOT/bin/ship" --merge <issue-id>'
PREFIX=$(printf '%s' "$RULE" | sed 's/^Bash(\(.*\)\*)$/\1/')
RUN=$(printf '%s' "$CMD" | sed 's/<issue-id>/2026-01-01-work/')
case "$RUN" in "$PREFIX"*) ;; *) fail "the rule prefix [$PREFIX] does not match [$RUN]" ;; esac
lacks "$R/skills/deliver/SKILL.md" '"$CLAUDE_PLUGIN_ROOT/bin/ship" <issue-id> --merge'
exit 0
