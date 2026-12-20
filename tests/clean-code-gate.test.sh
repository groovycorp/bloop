# guardrails puts the clean code rules a machine can check into the gate, per
# language in req 4, and records the tools it picked in .bloop/config.json
# under the keys bin/doctor reads. Then, on a Go repo, the template checks.sh
# with lint filled as errcheck stops at lint while a call's error is ignored,
# and passes once the error is handled.
. "$(dirname "$0")/lib.sh"

T="$CLAUDE_PLUGIN_ROOT/templates"
M="$CLAUDE_PLUGIN_ROOT/skills/guardrails/references/menus.md"
S="$CLAUDE_PLUGIN_ROOT/skills/guardrails/SKILL.md"

# The rule names, per tool
awk '$0 == "### The clean code rules in the gate" { on = 1; next } on && /^### / { exit } on' "$M" > "${TMPDIR:-/tmp}/.cc-gate.$$"
G="${TMPDIR:-/tmp}/.cc-gate.$$"
trap 'rm -f "$G"' EXIT
[ -s "$G" ] || fail "menus.md has no section: The clean code rules in the gate"
for t in '"strict": true' '"noUncheckedIndexedAccess": true' \
  'suspicious.noEmptyBlockStatements' 'suspicious.noExplicitAny' 'style.useThrowOnlyError' 'nursery.noFloatingPromises' \
  '`no-empty` with `allowEmptyCatch` left off' '@typescript-eslint/no-floating-promises' '@typescript-eslint/only-throw-error' \
  '@typescript-eslint/no-explicit-any' 'parserOptions.projectService' '--deny no-empty' 'typescript/no-floating-promises' '--type-aware' \
  '`errcheck`' 'check-blank: true' \
  '"S110"' '"BLE001"' '`E722`'; do
  has "$G" "$t"
done
rm -f "$G"

# guardrails records the static and verification sections
has "$S" '| 4 | lint, format, typecheck, boundary rules, duplicate code, unused code and dependencies, the clean code rules |'
has "$S" '+ the `static` section |'
has "$S" '+ the `verification` section |'
has "$S" '### req 4 and 5 · what the config records'

# The JSON guardrails shows is what bin/doctor reads: wrapped into a config,
# with nothing on PATH and no node_modules, doctor names every tool in it
fixture
awk '/^### req 4 and 5/ { on = 1 } on && /^```json$/ { inb = 1; next } inb && /^```$/ { exit } inb' "$S" > "$FIX/.example"
[ -s "$FIX/.example" ] || fail "guardrails shows no JSON example for the static section"
{ printf '{\n  "taskManagement": { "provider": "local", "issuesDir": ".bloop/issues" },\n'; cat "$FIX/.example"; printf '}\n'; } > .bloop/config.json
OLDPATH=$PATH
PATH=/usr/bin:/bin; export PATH
for t in biome tsc jscpd knip vitest; do
  command -v "$t" >/dev/null 2>&1 && skip "$t is in /usr/bin or /bin, so the doctor half cannot hide it"
done
"$BIN/doctor" --offline > "$FIX/.json" 2>/dev/null
for t in biome tsc jscpd knip vitest; do
  grep "\"id\":\"$t\"" "$FIX/.json" | grep -q '"level":"warn"' || fail "doctor did not warn about $t from the recorded static section"
done
PATH=$OLDPATH; export PATH

# The Go gate
command -v go >/dev/null 2>&1 || skip "go is not on PATH, so the Go fixture cannot run"
command -v golangci-lint >/dev/null 2>&1 || skip "golangci-lint is not on PATH, so the lint step cannot run"
case "$(golangci-lint --version 2>&1)" in
  *'version 2.'*) ;;
  *) skip "golangci-lint is not version 2: $(golangci-lint --version 2>&1 | head -1)" ;;
esac

rm -f .bloop/config.json "$FIX/.json" "$FIX/.example"
printf 'module example.com/fix\n\ngo 1.23\n' > go.mod
printf 'version: "2"\nlinters:\n  settings:\n    errcheck:\n      check-blank: true\n' > .golangci.yml
save() { printf 'package fix\n\nimport "os"\n\n%s\n' "$1" > save.go; }
save 'func Save(path string, data []byte) {
	os.WriteFile(path, data, 0o644)
}'
sed -e 's|^bloop_todo lint$|golangci-lint run --enable-only errcheck ./...|' \
    -e 's|^\([[:space:]]*\)bloop_todo [a-z]*$|\1true|' \
    "$T/checks.sh" > checks.sh
chmod +x checks.sh
grep -qE '^[[:space:]]*bloop_todo [a-z]+$' checks.sh && fail "a bloop_todo line was left in the filled checks.sh"
git add -A && git commit -qm fixture

gate_fails_at_lint() {
  if OUT=$(./checks.sh 2>&1); then fail "checks.sh passed with $1: $OUT"; fi
  LAST=$(printf '%s\n' "$OUT" | grep '^==> ' | tail -1)
  [ "$LAST" = '==> lint' ] || fail "checks.sh stopped at '$LAST', not at lint, with $1: $OUT"
  printf '%s' "$OUT" | grep -q '(errcheck)' || fail "the failure did not come from errcheck, with $1: $OUT"
}
gate_fails_at_lint 'an ignored error'

# check-blank: assigning the error to _ is still ignoring it
save 'func Save(path string, data []byte) {
	_ = os.WriteFile(path, data, 0o644)
}'
gate_fails_at_lint 'an error assigned to _'

save 'func Save(path string, data []byte) error {
	return os.WriteFile(path, data, 0o644)
}'
OUT=$(./checks.sh 2>&1) || fail "checks.sh failed once the error was handled: $OUT"
printf '%s' "$OUT" | grep -q 'all checks passed' || fail "checks.sh did not finish: $OUT"
