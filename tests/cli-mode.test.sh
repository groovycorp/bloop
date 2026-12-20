# npx @groovycorp/bloop mode prints the mode the way bin/mode reads it, and
# sets it from a person's terminal, printing who answers what differently as
# references/modes.md tables it. Only "mode" changes in the config, and an
# agent inside Claude Code cannot set it.
. "$(dirname "$0")/lib.sh"

cli_setup
MODES="$CLAUDE_PLUGIN_ROOT/references/modes.md"

# The questions the CLI prints are the questions modes.md tables, word for word
sed -n "s/^  \['\([^']*\)', { lite:.*/\1/p" "$CLI" > "$WORK/questions"
[ "$(wc -l < "$WORK/questions")" -ge 8 ] || fail "found only $(wc -l < "$WORK/questions") questions in cli/bloop.mjs"
while IFS= read -r q; do
  [ "$q" = Review ] && { has "$MODES" '## Review in `lite`'; continue; }
  has "$MODES" "| $q |"
done < "$WORK/questions"
has "$MODES" '| `maxRounds` | 5 | 3 | 3 |'
has "$CLI" 'maxRounds: { lite: 5, standard: 3, strict: 3 }'
has "$MODES" '| `concurrency` | 1 | 2 | 2 |'
has "$CLI" 'concurrency: { lite: 1, standard: 2, strict: 2 }'
has "$MODES" '| `autoBudget` | no cap | 12 | 12 |'
has "$CLI" "autoBudget: { lite: 'no cap', standard: 12, strict: 12 }"

# --- printing: the same answer bin/mode gives ---------------------------------------
same() { # <what> : bloop mode and bin/mode --name agree on the repo as it is
  a=$(bloop mode 2>/dev/null); b=$("$BIN/mode" --name 2>/dev/null)
  [ "$a" = "$b" ] || fail "$1: bloop mode says [$a], bin/mode says [$b]"
}
repo
same 'no config'
[ "$(bloop mode 2>/dev/null)" = strict ] || fail 'no config should read as strict'
bloop mode 2>&1 >/dev/null | grep -q 'there is no .bloop/config.json, so bloop reads it as strict' || fail 'no note on where strict came from'
mkdir .bloop
for c in '{ "mode": "standard" }' '{ "mode": "lite", "loop": { "mode": "strict" } }' '{ "mode": "loose" }' \
  '{ "loop": { "trustLevel": "trusted" } }' '{ "loop": { "trustLevel": "supervised" } }' \
  '{ "loop": { "mode": "brainrot", "trustLevel": "supervised" } }' '{ "taskManagement": { "provider": "local" } }'; do
  printf '%s\n' "$c" > .bloop/config.json
  same "$c"
done
printf '{ "loop": { "trustLevel": "trusted" } }\n' > .bloop/config.json
bloop mode 2>&1 >/dev/null | grep -q 'bin/doctor --fix' || fail 'an older config should point at bin/doctor --fix'

# --- setting -----------------------------------------------------------------------------
cat > .bloop/config.json <<'EOF'
{
  "mode": "strict",
  "taskManagement": { "provider": "local", "issuesDir": ".bloop/issues" },
  "loop": { "baseBranch": "main", "revertCeiling": 0.050 }
}
EOF
cp .bloop/config.json "$WORK/c0"

bloop mode lite > "$WORK/out" || fail "mode lite exited non-zero: $(cat "$WORK/out")"
has "$WORK/out" 'strict → lite'
has "$WORK/out" 'Merge, RISK: high'
has "$WORK/out" 'bloop merges, with a notice'
has "$WORK/out" 'Approve this plan?'
has "$WORK/out" 'reviewer-code, plus reviewer-security'
has "$WORK/out" 'loop.maxRounds 3 → 5'
has "$WORK/out" 'loop.autoBudget 12 → no cap'
has "$WORK/out" 'every check in checks.sh'
[ "$("$BIN/mode" --name)" = lite ] || fail 'bin/mode does not read the mode bloop mode wrote'
[ "$(sed 's/"lite"/"strict"/' .bloop/config.json)" = "$(cat "$WORK/c0")" ] || fail 'setting the mode changed another byte of the config'

bloop mode standard > "$WORK/out" || fail 'mode standard exited non-zero'
has "$WORK/out" 'lite → standard'
has "$WORK/out" '/bloop:sign <id> go'
has "$WORK/out" 'loop.maxRounds 5 → 3'

bloop mode strict > "$WORK/out" || fail 'mode strict exited non-zero'
has "$WORK/out" 'standard → strict'
has "$WORK/out" 'Merge, RISK: low or medium'
lacks "$WORK/out" 'Merge, RISK: high'
lacks "$WORK/out" 'loop.maxRounds'
cmp -s .bloop/config.json "$WORK/c0" || fail 'strict → lite → standard → strict did not come back to the same bytes'

bloop mode strict > "$WORK/out" || fail 'setting the same mode exited non-zero'
has "$WORK/out" 'already strict, nothing changed'
cmp -s .bloop/config.json "$WORK/c0" || fail 'setting the same mode changed the file'

# A number a person wrote in loop wins over the mode's default
printf '{ "mode": "lite", "loop": { "maxRounds": 4 } }\n' > .bloop/config.json
bloop mode standard > "$WORK/out" || fail 'mode standard over maxRounds 4 exited non-zero'
has "$WORK/out" 'loop.maxRounds stays 4'

# An older config: the top-level key goes in, the old one is left for bin/doctor --fix
printf '{ "loop": { "trustLevel": "trusted" } }\n' > .bloop/config.json
bloop mode lite > "$WORK/out" || fail 'mode lite over an older config exited non-zero'
has "$WORK/out" 'standard → lite'
has "$WORK/out" 'bin/doctor --fix takes it out'
[ "$(json .bloop/config.json '')" = '{"mode":"lite","loop":{"trustLevel":"trusted"}}' ] || fail "the older config became $(cat .bloop/config.json)"

# No config yet: it is created with the mode alone
repo
bloop mode standard > "$WORK/out" || fail 'mode standard with no config exited non-zero'
[ "$(json .bloop/config.json '')" = '{"mode":"standard"}' ] || fail "the new config is $(cat .bloop/config.json)"
has "$WORK/out" 'init also enables the plugin'

# --- what it refuses --------------------------------------------------------------------------
cp .bloop/config.json "$WORK/c1"
bloop mode loose > /dev/null 2>&1; code=$?
[ "$code" = 64 ] || fail "an unknown mode exited $code"
bloop mode lite strict > /dev/null 2>&1; code=$?
[ "$code" = 64 ] || fail "two mode names exited $code"
CLAUDECODE=1 HOME="$WORK/home" node "$CLI" mode lite > "$WORK/out" 2>&1; code=$?
[ "$code" = 1 ] || fail "mode lite inside Claude Code exited $code"
has "$WORK/out" 'from your own terminal'
cmp -s .bloop/config.json "$WORK/c1" || fail 'a refused mode change wrote the config'
# Reading it is fine anywhere
[ "$(CLAUDECODE=1 HOME="$WORK/home" node "$CLI" mode 2>/dev/null)" = standard ] || fail 'printing the mode inside Claude Code failed'
exit 0
