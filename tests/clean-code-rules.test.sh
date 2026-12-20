# references/clean-code.md holds every rule group the clean-code skill, build
# and reviewer-code judge by. Each rule row names who catches it, gate, reviewer
# or both, and the severity review gives it. It points at code-rules.md instead
# of repeating it.
. "$(dirname "$0")/lib.sh"

R="$CLAUDE_PLUGIN_ROOT/references/clean-code.md"
[ -f "$R" ] || fail "references/clean-code.md is missing"

for g in type error I/O log resource performance coupling; do
  grep -q "^| $g | " "$R" || fail "clean-code.md has no rule row for group: $g"
done

# The ideas each group has to carry
for t in '`strict`' '`noUncheckedIndexedAccess`' '`any`' \
  'empty catch' "Python's \`except: pass\`" "\`err\` nobody reads" 'bare string' 'typed error or a result value' \
  'timeout' '`AbortSignal`' '`context.Context`' 'backoff' 'jitter' \
  'structured fields' 'No secret, token' \
  'streamed' 'pools' 'compiled regexes' 'validators' 'backpressure' \
  'Measure before optimizing' 'No mutable state shared across modules'; do
  has "$R" "$t"
done

# Every rule row: a known owner, and a severity in review
BAD=$(awk -F' \\| ' '/^\| (type|error|I\/O|log|resource|performance|coupling) \| / {
  if ($3 !~ /^(gate|reviewer|both)/ || $4 !~ /\[(must|should)\]/) print }' "$R")
[ -z "$BAD" ] || fail "rule rows without an owner or a severity: $BAD"

has "$R" 'references/code-rules.md'
lacks "$R" '## The ladder'
