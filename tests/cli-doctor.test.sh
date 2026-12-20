# npx @groovycorp/bloop doctor checks the two files init writes, the
# .gitignore lines and whether this machine has bloop installed for the
# project. With an install it also runs that plugin's bin/doctor --offline.
# Nothing in it needs the network.
. "$(dirname "$0")/lib.sh"

cli_setup
R=$CLAUDE_PLUGIN_ROOT

# The installer has no way to reach the network: no http module, no fetch, no
# git ls-remote, and the plugin's doctor always runs with --offline
for s in 'node:http' 'node:https' 'node:net' 'fetch(' 'ls-remote'; do lacks "$CLI" "$s"; done
has "$CLI" "spawnSync(script, ['--offline']"

# --- nothing set up ------------------------------------------------------------------
repo
bloop doctor > "$WORK/out" 2>&1; code=$?
[ "$code" = 1 ] || fail "doctor on a bare repo exited $code"
has "$WORK/out" 'fail  No .claude/settings.json, so bloop is not enabled for this project'
has "$WORK/out" 'fail  No .bloop/config.json'
has "$WORK/out" '.gitignore lacks .worktrees/'
has "$WORK/out" 'warn  bloop is not installed for this project on this machine'
has "$WORK/out" 'claude plugin install bloop@bloop --scope project'
has "$WORK/out" 'No installed plugin was found, so only the files above were checked'

# --- after init, with no install --------------------------------------------------------
bloop init --mode standard > /dev/null || fail 'init failed'
bloop doctor > "$WORK/out" 2>&1; code=$?
[ "$code" = 0 ] || fail "doctor after init exited $code: $(cat "$WORK/out")"
has "$WORK/out" 'ok    .claude/settings.json enables bloop@bloop'
has "$WORK/out" 'ok    .claude/settings.json declares the bloop marketplace, github groovycorp/bloop'
has "$WORK/out" 'ok    .bloop/config.json sets mode standard'
has "$WORK/out" "ok    .gitignore has bloop's lines"
has "$WORK/out" 'warn  bloop is not installed for this project'
lacks "$WORK/out" 'fail'

# --- an install for this project: its bin/doctor runs, offline ----------------------------
printf '[{"id":"bloop@bloop","scope":"project","version":"abc123","projectPath":"%s","installPath":"%s"},{"id":"bloop@bloop","scope":"user","version":"def456","installPath":"/nowhere"}]\n' \
  "$WORK/repo" "$R" > "$WORK/installs.json"
bloop doctor > "$WORK/out" 2>&1; code=$?
[ "$code" = 0 ] || fail "doctor with an install exited $code: $(cat "$WORK/out")"
has "$WORK/out" 'ok    bloop is installed at project scope, version abc123'
has "$WORK/out" 'info  bloop is installed at both user and project scope'
has "$WORK/out" "$R/bin/doctor --offline"
has "$WORK/out" '"id":"latest","level":"info","message":"Skipped the version check, as asked with --offline"'
has "$WORK/out" '"area":"config","id":"mode","level":"ok","message":"mode is standard"'
has "$WORK/out" 'bloop doctor: '

# An install for another project does not count here
printf '[{"id":"bloop@bloop","scope":"project","projectPath":"/somewhere/else","installPath":"%s"}]\n' "$R" > "$WORK/installs.json"
bloop doctor > "$WORK/out" 2>&1
has "$WORK/out" 'warn  bloop is not installed for this project'
lacks "$WORK/out" 'bin/doctor --offline'

# BLOOP_PLUGIN_ROOT names a checkout to run instead
PLUGIN=$R bloop doctor > "$WORK/out" 2>&1 || fail "doctor with BLOOP_PLUGIN_ROOT exited non-zero: $(cat "$WORK/out")"
has "$WORK/out" "$R/bin/doctor --offline"
grep -qv '^plugin list --json$' "$WORK/claude.log" && fail "something ran claude for more than the plugin list: $(sort -u "$WORK/claude.log")"

# --- what it catches ------------------------------------------------------------------------
printf '[]\n' > "$WORK/installs.json"
printf '{ "enabledPlugins": { "bloop@bloop": false } }\n' > .claude/settings.local.json
bloop doctor > "$WORK/out" 2>&1
has "$WORK/out" 'warn  .claude/settings.local.json turns bloop@bloop off on this machine'
rm .claude/settings.local.json

printf '{ "loop": { "trustLevel": "trusted" } }\n' > .bloop/config.json
bloop doctor > "$WORK/out" 2>&1
has "$WORK/out" 'warn  .bloop/config.json sets the mode the older way, loop.trustLevel "trusted", read as standard'
has "$WORK/out" 'bin/doctor --fix'

printf '{ "mode": "loose" }\n' > .bloop/config.json
bloop doctor > "$WORK/out" 2>&1; code=$?
[ "$code" = 1 ] || fail "doctor on an invalid mode exited $code"
has "$WORK/out" 'fail  mode "loose" in .bloop/config.json is not lite, standard or strict'

printf '{ "permissions": {} }\n' > .claude/settings.json
bloop doctor > "$WORK/out" 2>&1; code=$?
[ "$code" = 1 ] || fail "doctor on settings without bloop exited $code"
has "$WORK/out" 'fail  .claude/settings.json does not enable bloop@bloop'
has "$WORK/out" 'fail  .claude/settings.json does not declare the bloop marketplace'

printf '{ "permissions": \n' > .claude/settings.json
bloop doctor > "$WORK/out" 2>&1; code=$?
[ "$code" = 1 ] || fail "doctor on broken settings exited $code"
has "$WORK/out" 'fail  .claude/settings.json is not valid JSON'

# No claude to ask
printf '{ "mode": "lite" }\n' > .bloop/config.json
env -u CLAUDECODE HOME="$WORK/home" BLOOP_CLAUDE="$WORK/no-such-claude" node "$CLI" doctor > "$WORK/out" 2>&1
has "$WORK/out" 'warn  Could not ask'
[ -z "$(find "$WORK/home" -type f)" ] || fail "doctor wrote under HOME: $(find "$WORK/home" -type f)"
exit 0
