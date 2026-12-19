# The template checks.sh stops at the "duplicate code" step when a Go repo has a
# copied block, and passes once the copy is gone. The step is filled the way
# guardrails fills it for Go, with dupl inside golangci-lint. Every other
# bloop_todo is filled with true, except "unused code and dependencies", which
# runs go mod tidy -diff with the module proxy off to prove it needs no network.
. "$(dirname "$0")/lib.sh"

T="$CLAUDE_PLUGIN_ROOT/templates"

# The template itself: both steps sit between boundary and unit, and the
# lockfile duplicate check lives in the audit workflow, not in the gate.
ORDER=$(grep -E '^step "' "$T/checks.sh" | tr '\n' '|')
case "$ORDER" in
  *'step "boundary"|step "duplicate code"|step "unused code and dependencies"|step "unit"|'*) ;;
  *) fail "templates/checks.sh steps are out of order: $ORDER" ;;
esac
has "$T/checks.sh" 'bloop_todo duplicates'
has "$T/checks.sh" 'bloop_todo unused'
has "$T/workflows/audit.yml" 'pnpm dedupe --check'
lacks "$T/checks.sh" 'dedupe'
lacks "$T/checks.sh" 'npx jscpd'
lacks "$T/checks.sh" 'npx knip'

command -v go >/dev/null 2>&1 || skip "go is not on PATH, so the Go fixture cannot run"
command -v golangci-lint >/dev/null 2>&1 || skip "golangci-lint is not on PATH, so the duplicate code step cannot run"
case "$(golangci-lint --version 2>&1)" in
  *'version 2.'*) ;;
  *) skip "golangci-lint is not version 2: $(golangci-lint --version 2>&1 | head -1)" ;;
esac

fixture
printf 'module example.com/fix\n\ngo 1.23\n' > go.mod
# dupl counts tokens. 50 keeps the fixture short. A real repo keeps the default
cat > .golangci.yml <<'YML'
version: "2"
linters:
  settings:
    dupl:
      threshold: 50
YML
body='func NAME(xs []int) int {
	total := 0
	for i, x := range xs {
		if i%2 == 0 && x > 0 {
			total += x * 2
		} else if x < 0 {
			total -= x
		} else {
			total += i
		}
	}
	return total
}'
printf 'package fix\n\n%s\n' "$(printf '%s' "$body" | sed 's/NAME/SumEven/')" > even.go
printf 'package fix\n\n%s\n' "$(printf '%s' "$body" | sed 's/NAME/SumOdd/')" > odd.go

sed -e 's|^bloop_todo duplicates$|golangci-lint run --enable-only dupl ./...|' \
    -e 's|^bloop_todo unused$|GOPROXY=off go mod tidy -diff|' \
    -e 's|^\([[:space:]]*\)bloop_todo [a-z]*$|\1true|' \
    "$T/checks.sh" > checks.sh
chmod +x checks.sh
lacks checks.sh 'bloop_todo duplicates'
grep -qE '^[[:space:]]*bloop_todo [a-z]+$' checks.sh && fail "a bloop_todo line was left in the filled checks.sh"
git add -A && git commit -qm fixture

# With the copy: the gate fails, and the duplicate code step is the last it reached
if OUT=$(./checks.sh 2>&1); then fail "checks.sh passed with a duplicated block: $OUT"; fi
LAST=$(printf '%s\n' "$OUT" | grep '^==> ' | tail -1)
[ "$LAST" = '==> duplicate code' ] || fail "checks.sh stopped at '$LAST', not at the duplicate code step: $OUT"
printf '%s' "$OUT" | grep -q '(dupl)' || fail "the failure did not come from dupl: $OUT"

# Without it: every step passes
git rm -q odd.go && git commit -qm 'remove the copy'
OUT=$(./checks.sh 2>&1) || fail "checks.sh failed after the copy was removed: $OUT"
printf '%s' "$OUT" | grep -q '==> unused code and dependencies' || fail "the unused step did not run: $OUT"
printf '%s' "$OUT" | grep -q 'all checks passed' || fail "checks.sh did not finish: $OUT"
