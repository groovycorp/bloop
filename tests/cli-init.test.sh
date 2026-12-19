# npx @groovycorp/bloop init sets bloop up for one project. In an empty repo it
# writes .claude/settings.json, .bloop/config.json and .gitignore. In a repo
# that has them already it adds bloop's keys and leaves every other byte
# alone. It never writes outside the project, never installs anything, and
# never picks the mode for a person.
. "$(dirname "$0")/lib.sh"

command -v node >/dev/null 2>&1 || skip 'node is not installed, so the npm installer cannot run'
CLI="$CLAUDE_PLUGIN_ROOT/cli/bloop.mjs"
WORK=$(mktemp -d 2>/dev/null || mktemp -d -t bloop-test)
WORK=$(cd "$WORK" && pwd -P)
trap 'rm -rf "$WORK"' EXIT

# A claude stub: it logs every call and lists the installs in $WORK/installs.json
mkdir -p "$WORK/home"
printf '[]\n' > "$WORK/installs.json"
cat > "$WORK/claude" <<EOF
#!/bin/sh
printf '%s\n' "\$*" >> "$WORK/claude.log"
[ "\$*" = 'plugin list --json' ] && cat "$WORK/installs.json"
exit 0
EOF
chmod +x "$WORK/claude"
bloop() { env -u CLAUDECODE HOME="$WORK/home" BLOOP_CLAUDE="$WORK/claude" node "$CLI" "$@" < /dev/null; }
json() { node -e 'const v = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8")); const r = eval("v" + process.argv[2]); console.log(r === undefined ? "" : JSON.stringify(r))' "$@"; }
repo() { rm -rf "$WORK/repo"; mkdir "$WORK/repo"; cd "$WORK/repo" || exit 1; git init -q; }

# --- an empty repo ---------------------------------------------------------------
repo
bloop init --mode lite > "$WORK/out" || fail "init --mode lite exited non-zero: $(cat "$WORK/out")"
[ "$(json .claude/settings.json '.enabledPlugins["bloop@bloop"]')" = true ] || fail 'enabledPlugins "bloop@bloop" is not true'
[ "$(json .claude/settings.json '.extraKnownMarketplaces.bloop')" = '{"source":{"source":"github","repo":"groovycorp/bloop"},"autoUpdate":true}' ] \
  || fail "the bloop marketplace is $(json .claude/settings.json '.extraKnownMarketplaces.bloop')"
[ "$(json .claude/settings.json '.permissions')" = '' ] || fail 'init wrote a permissions block'
[ "$(json .bloop/config.json '')" = '{"mode":"lite"}' ] || fail "the config is $(cat .bloop/config.json)"
for l in .worktrees/ .bloop/board/ .bloop/serve/ .bloop/grants.tsv; do grep -qxF "$l" .gitignore || fail ".gitignore lacks $l"; done
has "$WORK/out" '/bloop:init'
has "$WORK/out" "claude plugin install bloop@bloop --scope project"
[ -z "$(find "$WORK/home" -type f)" ] || fail "init wrote under HOME: $(find "$WORK/home" -type f)"
grep -v '^plugin list --json$' "$WORK/claude.log" && fail 'init ran claude for something other than reading the plugin list'

# Running it again changes nothing
cp .claude/settings.json "$WORK/s1"; cp .bloop/config.json "$WORK/c1"; cp .gitignore "$WORK/g1"
bloop init --mode lite > "$WORK/out" || fail 'a second init exited non-zero'
cmp -s .claude/settings.json "$WORK/s1" && cmp -s .bloop/config.json "$WORK/c1" && cmp -s .gitignore "$WORK/g1" \
  || fail 'a second init changed a file'

# --- a repo with settings and a config already -------------------------------------
repo
mkdir -p .claude .bloop
cat > .claude/settings.json <<'EOF'
{
    "permissions": { "allow": ["Bash(npm test)"], "deny": [] },
    "hooks": {
        "PreToolUse": [{ "matcher": "Write", "hooks": [{ "type": "command", "command": ".claude/hooks/protect-paths.sh" }] }]
    },
    "enabledPlugins": {
        "other@tools": true,
        "bloop@bloop": false
    },
    "extraKnownMarketplaces": {
        "tools": { "source": { "source": "git", "url": "https://git.example.com/tools.git" } }
    },
    "cleanupPeriodDays": 30.0
}
EOF
cat > .bloop/config.json <<'EOF'
{
  "mode": "standard",
  "taskManagement": { "provider": "local", "issuesDir": ".bloop/issues" },
  "loop": { "baseBranch": "main", "revertCeiling": 0.050 }
}
EOF
printf 'node_modules/\n.worktrees/' > .gitignore
cp .claude/settings.json "$WORK/s0"; cp .bloop/config.json "$WORK/c0"

bloop init --yes > "$WORK/out" || fail "init --yes exited non-zero: $(cat "$WORK/out")"
# Every old key holds the value it had
for k in .permissions .hooks '.enabledPlugins["other@tools"]' .extraKnownMarketplaces.tools .cleanupPeriodDays; do
  [ "$(json .claude/settings.json "$k")" = "$(json "$WORK/s0" "$k")" ] || fail "settings key $k changed"
done
for k in .taskManagement .loop; do
  [ "$(json .bloop/config.json "$k")" = "$(json "$WORK/c0" "$k")" ] || fail "config key $k changed"
done
[ "$(json .bloop/config.json .mode)" = '"standard"' ] || fail '--yes replaced a mode a person had set'
cmp -s .bloop/config.json "$WORK/c0" || fail 'the config changed though its mode was already set'
[ "$(json .claude/settings.json '.enabledPlugins["bloop@bloop"]')" = true ] || fail 'bloop@bloop: false was not turned on'
[ "$(json .claude/settings.json '.extraKnownMarketplaces.bloop.source.repo')" = '"groovycorp/bloop"' ] || fail 'the bloop marketplace was not added'
# Byte for byte: the old lines are all still there, the spellings 30.0 and 0.050
# included. The only line that differs is the last member, which gains a comma,
# and the bloop@bloop value that turned true
diff "$WORK/s0" .claude/settings.json | sed -n 's/^< //p' > "$WORK/gone"
while IFS= read -r line; do
  case "$line" in
    *'"bloop@bloop": false') grep -qxF "$(printf '%s' "$line" | sed 's/false$/true/')" .claude/settings.json || fail "lost: $line" ;;
    *) grep -qxF "$line," .claude/settings.json || fail "a line changed beyond a trailing comma: $line" ;;
  esac
done < "$WORK/gone"
[ "$(wc -l < "$WORK/gone")" -le 2 ] || fail "init rewrote more than it added: $(cat "$WORK/gone")"
has .claude/settings.json '"cleanupPeriodDays": 30.0'
has .claude/settings.json '        "other@tools": true,'
head -c 12 .gitignore | grep -q 'node_modules' || fail '.gitignore lost its first line'
grep -qxF '.worktrees/' .gitignore && [ "$(grep -cxF '.worktrees/' .gitignore)" = 1 ] || fail '.gitignore got .worktrees/ twice'
grep -qxF '.bloop/board/' .gitignore || fail '.gitignore lacks .bloop/board/'

# --mode names a new mode, and only the mode changes
bloop init --mode strict > "$WORK/out" || fail 'init --mode strict exited non-zero'
[ "$(json .bloop/config.json .mode)" = '"strict"' ] || fail '--mode strict did not set the mode'
[ "$(sed 's/"strict"/"standard"/' .bloop/config.json)" = "$(cat "$WORK/c0")" ] || fail 'setting the mode changed another byte of the config'

# A config with no mode gets it as its first key
printf '{\n  "loop": { "baseBranch": "main" }\n}\n' > .bloop/config.json
bloop init --mode standard > /dev/null || fail 'init on a config without mode exited non-zero'
[ "$(sed -n 2p .bloop/config.json)" = '  "mode": "standard",' ] || fail "mode is not the first key: $(cat .bloop/config.json)"
[ "$(json .bloop/config.json .loop)" = '{"baseBranch":"main"}' ] || fail 'loop changed'

# A marketplace named bloop that points elsewhere, a local clone say, is kept
repo
mkdir -p .claude
printf '{ "extraKnownMarketplaces": { "bloop": { "source": { "source": "directory", "path": "/src/bloop" } } } }\n' > .claude/settings.json
bloop init --mode lite > "$WORK/out" || fail 'init with a local bloop marketplace exited non-zero'
[ "$(json .claude/settings.json '.extraKnownMarketplaces.bloop.source.source')" = '"directory"' ] || fail 'the local bloop marketplace was replaced'
has "$WORK/out" 'kept the "bloop" marketplace already declared'
[ "$(json .claude/settings.json '.enabledPlugins["bloop@bloop"]')" = true ] || fail 'one-line settings did not get enabledPlugins'

# --- what it refuses ------------------------------------------------------------------
# No terminal and no --mode: nothing is written
repo
bloop init > "$WORK/out" 2>&1; code=$?
[ "$code" = 64 ] || fail "init with no terminal and no --mode exited $code"
[ ! -e .claude ] && [ ! -e .bloop ] || fail 'init wrote files without a mode'

# Inside Claude Code an agent cannot pick the mode
CLAUDECODE=1 HOME="$WORK/home" BLOOP_CLAUDE="$WORK/claude" node "$CLI" init --mode lite > "$WORK/out" 2>&1; code=$?
[ "$code" = 1 ] || fail "init inside Claude Code exited $code"
has "$WORK/out" "from your own terminal"
[ ! -e .bloop ] || fail 'init inside Claude Code wrote the config'

# Broken JSON: nothing is written, the broken file stays as it was
mkdir -p .claude
printf '{ "permissions": \n' > .claude/settings.json
bloop init --mode lite > "$WORK/out" 2>&1; code=$?
[ "$code" = 1 ] || fail "init on broken settings exited $code"
[ "$(cat .claude/settings.json)" = '{ "permissions": ' ] || fail 'init changed a broken settings file'
[ ! -e .bloop ] || fail 'init wrote the config though settings were broken'

# --- an install already on this machine -------------------------------------------------
repo
printf '[{"id":"bloop@bloop","scope":"project","projectPath":"%s","installPath":"/x"}]\n' "$WORK/repo" > "$WORK/installs.json"
bloop init --mode standard > "$WORK/out" || fail 'init with an install exited non-zero'
has "$WORK/out" 'already installed at project scope'
lacks "$WORK/out" 'claude plugin install'
exit 0
