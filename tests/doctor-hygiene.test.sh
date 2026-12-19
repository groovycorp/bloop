# bin/doctor warns when a tool that config.json names for the duplicate code
# or unused code step is not on PATH, and adds an info check when checks.sh has
# no step for either.
. "$(dirname "$0")/lib.sh"

fixture

# Only the system directories, so no Go, Node or Python tool is found
PATH=/usr/bin:/bin; export PATH
for t in golangci-lint go jscpd knip deptry pylint; do
  command -v "$t" >/dev/null 2>&1 && skip "$t is in /usr/bin or /bin, so this test cannot hide it"
done

config() {
  printf '{\n  "taskManagement": { "provider": "local", "issuesDir": ".bloop/issues" },\n  "static": { "duplicates": "%s", "unused": "%s" }\n}\n' "$1" "$2" > .bloop/config.json
}
doctor() { "$BIN/doctor" --offline > "$FIX/.json" 2>/dev/null; }
# check_line <id>: the JSON line of one check, empty when doctor did not report it
check_line() { grep "\"id\":\"$1\"" "$FIX/.json" || :; }

# A checks.sh from before the two steps existed
printf '#!/bin/sh\nstep "boundary"\ntrue\nstep "unit"\ntrue\n' > checks.sh
chmod +x checks.sh

config dupl go-mod-tidy
doctor
L=$(check_line golangci-lint)
case "$L" in *'"level":"warn"'*'config names dupl, but golangci-lint is not on PATH'*) ;; *) fail "no warning for dupl without golangci-lint: $L" ;; esac
L=$(check_line go)
case "$L" in *'"level":"warn"'*'config names go-mod-tidy, but go is not on PATH'*) ;; *) fail "no warning for go-mod-tidy without go: $L" ;; esac
L=$(check_line hygiene-duplicate)
case "$L" in *'"level":"info"'*"no 'duplicate code' step"*) ;; *) fail "no info for a missing duplicate code step: $L" ;; esac
L=$(check_line hygiene-unused)
case "$L" in *'"level":"info"'*"no 'unused code and dependencies' step"*) ;; *) fail "no info for a missing unused step: $L" ;; esac

config jscpd knip
doctor
case "$(check_line jscpd)" in *'"level":"warn"'*) ;; *) fail "no warning for jscpd with no node_modules and nothing on PATH" ;; esac
case "$(check_line knip)" in *'"level":"warn"'*) ;; *) fail "no warning for knip with no node_modules and nothing on PATH" ;; esac
# Installed as dev dependencies, the gate finds them in node_modules
mkdir node_modules
doctor
[ -z "$(check_line jscpd)" ] || fail "jscpd warned although node_modules exists: $(check_line jscpd)"
[ -z "$(check_line knip)" ] || fail "knip warned although node_modules exists: $(check_line knip)"
rmdir node_modules

config pylint deptry
doctor
case "$(check_line pylint)" in *'"level":"warn"'*) ;; *) fail "no warning for pylint off PATH" ;; esac
case "$(check_line deptry)" in *'"level":"warn"'*) ;; *) fail "no warning for deptry off PATH" ;; esac

# A checks.sh with both steps gets no info, whatever fills them
printf '#!/bin/sh\nstep "duplicate code"\ntrue\nstep "unused code and dependencies"\ntrue\n' > checks.sh
doctor
[ -z "$(check_line hygiene-duplicate)" ] || fail "info for a duplicate code step that exists"
[ -z "$(check_line hygiene-unused)" ] || fail "info for an unused step that exists"

# No checks.sh at all is a different problem, not this one
rm checks.sh
doctor
[ -z "$(check_line hygiene-duplicate)" ] || fail "info about a step with no checks.sh at all"
