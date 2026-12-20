# /bloop:auto is the one driver. autopilot, bypass and brainrot are gone, and no
# tracked file names them as commands outside the migration row in
# references/modes.md and PLAN-overhaul.md. auto takes an issue id, --next and
# --all, reads the mode from the config only, and keeps the board run's log.
. "$(dirname "$0")/lib.sh"

R="$CLAUDE_PLUGIN_ROOT"
A="$R/skills/auto/SKILL.md"

for s in autopilot bypass brainrot; do
  [ -e "$R/skills/$s" ] && fail "skills/$s is still there"
done
[ -e "$R/templates/autopilot.md" ] && fail 'templates/autopilot.md is still there'
[ -f "$R/templates/auto-all.md" ] || fail 'templates/auto-all.md, the board run log, is missing'

# Only the migration row may still name the old commands
LEFT=$(git -C "$R" grep -n -E 'bloop:(bypass|autopilot|brainrot)|skills/(bypass|autopilot|brainrot)|autopilot --bypass' \
  -- . ':!PLAN-overhaul.md' ':!tests/auto-one-driver.test.sh' 2>/dev/null \
  | grep -v '^references/modes.md:.*| set `mode: lite` with `bloop mode lite`, then `/bloop:auto --all` |$' || :)
[ -z "$LEFT" ] || fail "an old command is still named: $LEFT"
has "$R/references/modes.md" '| `/bloop:bypass`, `/bloop:autopilot`, `/bloop:brainrot` | set `mode: lite` with `bloop mode lite`, then `/bloop:auto --all` |'

# No skill passes a mode for one run any more
LEFT=$(git -C "$R" grep -n -e '--mode lite' -e 'passes you for this run' -e 'passes it for this run' -- skills references 2>/dev/null || :)
[ -z "$LEFT" ] || fail "a skill still takes a mode for one run: $LEFT"

# auto documents the three ways to run
grep -q '^description:.*--next.*--all' "$A" || fail 'the description does not name --next and --all'
grep -q '^argument-hint: "<issue-id> | --next | --all"$' "$A" || fail 'argument-hint does not list the three ways to run'
has "$A" '| `/bloop:auto <issue-id>` |'
has "$A" '| `/bloop:auto --next` |'
has "$A" '| `/bloop:auto --all` |'
has "$A" '## Board run'
has "$A" 'templates/auto-all.md'
has "$A" '"$CLAUDE_PLUGIN_ROOT/bin/mode"'
has "$A" 'autoBudget'
has "$A" 'concurrency'
has "$A" '**The mode comes from the config and nothing else.**'
has "$R/README.md" '/bloop:auto --all'
exit 0
