# The README installs bloop per project with npx first, says what init writes
# and the install step each clone needs, keeps the user-scope route as the
# fallback, and lists every command the installer has.
. "$(dirname "$0")/lib.sh"

R=$CLAUDE_PLUGIN_ROOT/README.md

# The Install section, up to the next "## "
S=$(mktemp 2>/dev/null || mktemp -t bloop-test)
trap 'rm -f "$S"' EXIT
sed -n '/^## Install$/,/^## [^I]/p' "$R" > "$S"

# npx is the first command in it, and the fallback comes after
first=$(sed -n '/^```bash$/{n;p;q;}' "$S")
[ "$first" = 'npx @groovycorp/bloop init' ] || fail "the first command under Install is [$first], not npx @groovycorp/bloop init"
has "$S" 'claude plugin install bloop@bloop --scope project'
has "$S" '/bloop:init'
has "$S" '`.claude/settings.json`'
has "$S" '`.bloop/config.json`'
has "$S" 'never `~/.claude`'
has "$S" 'does not see bloop'
has "$S" '### Install for every project instead'
has "$S" '/plugin install bloop@bloop'
npx_line=$(grep -n 'npx @groovycorp/bloop init' "$S" | head -1 | cut -d: -f1)
user_line=$(grep -n '^/plugin install bloop@bloop$' "$S" | head -1 | cut -d: -f1)
[ "$npx_line" -lt "$user_line" ] || fail 'the user-scope route comes before npx'

# Every command the installer's help lists is in the README
for c in init mode doctor remove; do
  grep -Eq "^  $c( |$)" "$CLAUDE_PLUGIN_ROOT/cli/bloop.mjs" || fail "cli/bloop.mjs help has no $c"
  has "$S" "npx @groovycorp/bloop $c"
done

# The package name matches package.json, and the README says it is not on npm yet
grep -q '"name": "@groovycorp/bloop"' "$CLAUDE_PLUGIN_ROOT/package.json" || fail 'package.json is not @groovycorp/bloop'
if grep -q '"private": true' "$CLAUDE_PLUGIN_ROOT/package.json"; then
  has "$S" 'The package is not on npm yet'
fi
exit 0
