# npx @groovycorp/bloop remove takes bloop's two keys out of
# .claude/settings.json and nothing else, so init then remove gives back the
# file byte for byte. .bloop/ stays unless --purge, which a person confirms
# or passes --yes for, and which an agent inside Claude Code cannot run.
. "$(dirname "$0")/lib.sh"

cli_setup

# --- init then remove: the settings come back byte for byte -------------------------
repo
mkdir -p .claude
cat > .claude/settings.json <<'EOF'
{
  "permissions": {
    "allow": ["Bash(npm test)", "Bash(\"$CLAUDE_PLUGIN_ROOT/bin/ship\" --merge *)"]
  },
  "enabledPlugins": { "other@tools": true },
  "extraKnownMarketplaces": {
    "tools": { "source": { "source": "git", "url": "https://git.example.com/tools.git" } }
  },
  "cleanupPeriodDays": 30.0
}
EOF
cp .claude/settings.json "$WORK/s0"
bloop init --mode lite > /dev/null || fail 'init failed'
cmp -s .claude/settings.json "$WORK/s0" && fail 'init did not change the settings'
cp .gitignore "$WORK/g1"; cp .bloop/config.json "$WORK/c1"

bloop remove > "$WORK/out" || fail "remove exited non-zero: $(cat "$WORK/out")"
cmp -s .claude/settings.json "$WORK/s0" || { diff "$WORK/s0" .claude/settings.json; fail 'remove did not give back the settings as they were'; }
has "$WORK/out" 'removed enabledPlugins "bloop@bloop" · extraKnownMarketplaces "bloop"'
has "$WORK/out" 'kept. remove --purge deletes it'
has "$WORK/out" "still holds bloop's merge rule"
has "$WORK/out" 'claude plugin uninstall bloop@bloop --scope project'
cmp -s .bloop/config.json "$WORK/c1" || fail 'remove touched .bloop/config.json'
cmp -s .gitignore "$WORK/g1" || fail 'remove touched .gitignore'

# Again: nothing left to remove
bloop remove > "$WORK/out" || fail 'a second remove exited non-zero'
has "$WORK/out" 'had no bloop keys'
cmp -s .claude/settings.json "$WORK/s0" || fail 'a second remove changed the settings'

# Settings that held only bloop's keys come back as an empty object
repo
bloop init --mode standard > /dev/null || fail 'init failed'
bloop remove > "$WORK/out" || fail 'remove failed'
[ "$(json .claude/settings.json '')" = '{}' ] || fail "settings with only bloop's keys became $(cat .claude/settings.json)"
lacks "$WORK/out" "merge rule"

# No settings at all
repo
bloop remove > "$WORK/out" || fail 'remove with no settings exited non-zero'
has "$WORK/out" 'not there'
[ ! -e .claude ] || fail 'remove created .claude/'

# --- --purge ------------------------------------------------------------------------------
repo
bloop init --mode lite > /dev/null || fail 'init failed'
mkdir -p .bloop/issues/2026-01-01-work && printf 'x\n' > .bloop/issues/2026-01-01-work/issue.md
cp .claude/settings.json "$WORK/s1"

# No terminal to confirm and no --yes: nothing changes
bloop remove --purge > "$WORK/out" 2>&1; code=$?
[ "$code" = 64 ] || fail "remove --purge with no terminal exited $code"
[ -f .bloop/issues/2026-01-01-work/issue.md ] || fail 'remove --purge deleted .bloop/ without a yes'
cmp -s .claude/settings.json "$WORK/s1" || fail 'a refused purge still changed the settings'

# An agent inside Claude Code cannot purge, even with --yes
CLAUDECODE=1 HOME="$WORK/home" node "$CLI" remove --purge --yes > "$WORK/out" 2>&1; code=$?
[ "$code" = 1 ] || fail "remove --purge inside Claude Code exited $code"
has "$WORK/out" 'from your own terminal'
[ -d .bloop ] || fail 'remove --purge inside Claude Code deleted .bloop/'

bloop remove --purge --yes > "$WORK/out" || fail "remove --purge --yes exited non-zero: $(cat "$WORK/out")"
[ ! -e .bloop ] || fail 'remove --purge --yes left .bloop/'
[ "$(json .claude/settings.json '')" = '{}' ] || fail 'remove --purge --yes left bloop keys'
has "$WORK/out" 'deleted'
grep -qxF '.worktrees/' .gitignore || fail 'remove touched .gitignore'

bloop remove --bogus > /dev/null 2>&1; code=$?
[ "$code" = 64 ] || fail "an unknown flag exited $code"
[ -z "$(find "$WORK/home" -type f)" ] || fail "remove wrote under HOME: $(find "$WORK/home" -type f)"
exit 0
