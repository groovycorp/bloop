# guardrails keeps a mode that .bloop/config.json already holds, such as one
# npx @groovycorp/bloop init wrote, and only shows it. It asks the req 15 menu
# only when bin/mode reads no top-level mode, as init already does. bin/mode
# says where the mode came from, which is what the skill reads.
. "$(dirname "$0")/lib.sh"

S="$CLAUDE_PLUGIN_ROOT/skills/guardrails/SKILL.md"
M="$CLAUDE_PLUGIN_ROOT/skills/guardrails/references/menus.md"
I="$CLAUDE_PLUGIN_ROOT/skills/init/SKILL.md"

has "$S" '**Keep a `mode` that is already there.**'
has "$S" 'When `from` is `mode`, the config already holds `lite`, `standard` or `strict`, often written by `npx @groovycorp/bloop init`: do not ask the menu and do not write the key. Only show it'
has "$S" 'Ask the menu only when `from` is `default`, `invalid`, `loop.mode` or `loop.trustLevel`, or when the person asked in this session to change the mode.'
has "$M" '**Skip it when `bin/mode` says `from` is `mode`**'
has "$I" '**Keep a `mode` key that is already there**'
has "$I" 'asks the person in req 15 only when there is none'

# The keep rule comes before the menu in the mode section
awk '/^#### `mode`/ { on = 1 } on' "$S" > "${TMPDIR:-/tmp}/.gk.$$"
k=$(grep -n 'Keep a `mode` that is already there' "${TMPDIR:-/tmp}/.gk.$$" | head -1 | cut -d: -f1)
a=$(grep -n 'Ask it as the menu in `references/menus.md`' "${TMPDIR:-/tmp}/.gk.$$" | head -1 | cut -d: -f1)
rm -f "${TMPDIR:-/tmp}/.gk.$$"
[ -n "$k" ] && [ -n "$a" ] && [ "$k" -lt "$a" ] || fail 'the keep rule does not come before the menu in #### `mode`'

# bin/mode tells the two cases apart: a written mode, and none
fixture
[ "$("$BIN/mode" | sed -n 's/.*"from":"\([^"]*\)".*/\1/p')" = default ] || fail 'a config with no mode does not read from default'
printf '{ "mode": "lite", "taskManagement": { "provider": "local", "issuesDir": ".bloop/issues" } }\n' > .bloop/config.json
[ "$("$BIN/mode" | sed -n 's/.*"from":"\([^"]*\)".*/\1/p')" = mode ] || fail 'a written mode does not read from mode'
exit 0
