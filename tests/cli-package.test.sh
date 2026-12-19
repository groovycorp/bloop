# The npm package holds the installer and nothing else: npm pack lists only
# cli/, package.json, the README and the licence, never site/, drafts/, temp/,
# tests/ or .bloop/. The CLI answers --help with Node alone.
. "$(dirname "$0")/lib.sh"

command -v node >/dev/null 2>&1 || skip 'node is not installed, so the npm installer cannot run'
command -v npm >/dev/null 2>&1 || skip 'npm is not installed, so npm pack cannot list the package'
R=$CLAUDE_PLUGIN_ROOT
OUT=$(mktemp -d 2>/dev/null || mktemp -d -t bloop-test)
trap 'rm -rf "$OUT"' EXIT

node "$R/cli/bloop.mjs" --help > "$OUT/help" || fail 'bloop --help exited non-zero'
has "$OUT/help" 'sets up bloop for this project only'
node "$R/cli/bloop.mjs" --version > "$OUT/version" || fail 'bloop --version exited non-zero'
grep -qx '[0-9][0-9.]*' "$OUT/version" || fail "bloop --version printed $(cat "$OUT/version")"
node "$R/cli/bloop.mjs" no-such-command >/dev/null 2>&1
[ $? = 64 ] || fail 'an unknown command should exit 64'

# The package.json the tarball carries: a bin named bloop, no dependencies
node -e '
  const p = require(process.argv[1]);
  if (p.name !== "@groovycorp/bloop") throw new Error("name is " + p.name);
  if (!p.bin || p.bin.bloop !== "cli/bloop.mjs") throw new Error("bin.bloop is not cli/bloop.mjs");
  if (p.dependencies && Object.keys(p.dependencies).length) throw new Error("it has runtime dependencies");
' "$R/package.json" || fail 'package.json is not the installer package'
head -1 "$R/cli/bloop.mjs" | grep -qx '#!/usr/bin/env node' || fail 'cli/bloop.mjs has no node shebang, so npx cannot run it'

(cd "$R" && npm pack --dry-run --json 2>/dev/null) > "$OUT/pack.json" || fail 'npm pack --dry-run failed'
node -e '
  const files = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"))[0].files.map((f) => f.path);
  const ok = (p) => p.startsWith("cli/") || ["package.json", "README.md", "LICENSE"].includes(p);
  const bad = files.filter((p) => !ok(p));
  if (bad.length) throw new Error("the tarball ships " + bad.join(", "));
  if (!files.includes("cli/bloop.mjs")) throw new Error("the tarball has no cli/bloop.mjs");
' "$OUT/pack.json" || fail 'npm pack lists files the installer does not need'
exit 0
