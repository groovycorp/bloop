# guardrails asks, for each language in req 4, which duplicate code check and
# which unused code or dependency check to run, offers Skip for both, and tells
# a repo with code already in it to start from a ceiling that only goes down.
. "$(dirname "$0")/lib.sh"

M="$CLAUDE_PLUGIN_ROOT/skills/guardrails/references/menus.md"
S="$CLAUDE_PLUGIN_ROOT/skills/guardrails/SKILL.md"

# The text of one language's section in req 4, up to the next ### heading
section() {
  awk -v h="### $1" '$0 == h { on = 1; next } on && /^##/ { exit } on' "$M" > "$FIX/.section"
  [ -s "$FIX/.section" ] || fail "menus.md has no section: $1"
}
FIX=$(mktemp -d); trap 'rm -rf "$FIX"' EXIT

section 'TypeScript or JavaScript'
has "$FIX/.section" '**Which duplicate code check?**'
has "$FIX/.section" '**Which unused code and dependency check?**'
has "$FIX/.section" '**jscpd** ← recommended'
has "$FIX/.section" '**knip** ← recommended'
has "$FIX/.section" 'knip --dependencies'
[ "$(grep -c '| Skip |' "$FIX/.section")" -ge 3 ] || fail "TS menus lack a Skip on each hygiene question"

section 'Go'
has "$FIX/.section" '**Which duplicate code check?**'
has "$FIX/.section" '**Which unused code and dependency check?**'
has "$FIX/.section" '`dupl` in golangci-lint'
has "$FIX/.section" '`go mod tidy -diff`'
has "$FIX/.section" 'Go 1.23 or newer'
has "$FIX/.section" 'go mod download'
has "$FIX/.section" '| jscpd |'

section 'Python'
has "$FIX/.section" '**Which duplicate code check?**'
has "$FIX/.section" '**Which unused dependency check?**'
has "$FIX/.section" '--enable=duplicate-code'
has "$FIX/.section" '**deptry** ← recommended'
has "$FIX/.section" 'DEP001'
has "$FIX/.section" 'DEP002'
has "$FIX/.section" '| jscpd |'

section 'Existing code: start from a ceiling'
has "$FIX/.section" 'the ceiling only goes down'
has "$FIX/.section" '--threshold'
has "$FIX/.section" '--max-issues'
has "$FIX/.section" 'new-from-rev'
has "$FIX/.section" 'shortcut marker'
has "$FIX/.section" 'A new repo starts at zero'
has "$FIX/.section" 'pnpm dedupe --check'

has "$S" '| 4 | lint, format, typecheck, boundary rules, duplicate code, unused code and dependencies, the clean code rules |'
has "$S" 'mode `lite`'
has "$S" 'Never drop them to make the gate faster'
grep -q '^description:.*duplicate code' "$S" || fail "the guardrails description does not mention duplicate code"
