# bin/detect reports static.duplicates and static.unused from what a repo
# already has: knip and jscpd in package.json, dupl in .golangci.yml with
# go mod tidy -diff in checks.sh, pylint duplicate-code and deptry in
# pyproject.toml, and null for both in a repo with none of them.
. "$(dirname "$0")/lib.sh"

# expect <label> <duplicates> <unused>, with null meaning the field is empty
expect() {
  "$BIN/detect" > "$FIX/.json" || fail "$1: bin/detect exited $?"
  for pair in "duplicates:$2" "unused:$3"; do
    key=${pair%%:*}; want=${pair#*:}
    [ "$want" = null ] && line="\"$key\": null" || line="\"$key\": \"$want\""
    grep -qF "$line" "$FIX/.json" || fail "$1: wanted $line, got: $(grep "\"$key\"" "$FIX/.json")"
  done
}
reset() { find . -mindepth 1 -maxdepth 1 ! -name .git ! -name .bloop -exec rm -rf {} +; }

fixture

expect empty null null

cat > package.json <<'JSON'
{
  "name": "fix",
  "devDependencies": { "jscpd": "^4.0.5", "knip": "^5.0.0" }
}
JSON
expect typescript jscpd knip

reset
printf 'module example.com/fix\n\ngo 1.23\n' > go.mod
printf 'version: "2"\nlinters:\n  enable:\n    - dupl\n    - unused\n' > .golangci.yml
printf '#!/bin/sh\nstep "unused code and dependencies"\ngo mod tidy -diff\n' > checks.sh
expect go dupl go-mod-tidy

# A settings block for dupl does not turn the linter on
printf 'version: "2"\nlinters:\n  settings:\n    dupl:\n      threshold: 100\n' > .golangci.yml
rm checks.sh
expect 'go, dupl only configured' null null

reset
cat > pyproject.toml <<'TOML'
[project]
name = "fix"
dependencies = ["httpx"]

[tool.pylint."messages control"]
disable = ["all"]
enable = ["duplicate-code"]

[tool.deptry]
known_first_party = ["fix"]
TOML
expect python pylint deptry
