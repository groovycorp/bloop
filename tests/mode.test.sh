# bin/mode and bin/job read "mode" from .bloop/config.json, with the loop
# numbers each mode brings, and an explicit loop value wins over the default.
. "$(dirname "$0")/lib.sh"

fixture
config() { printf '%s\n' "$1" > .bloop/config.json; }
TM='"taskManagement": { "provider": "local", "issuesDir": ".bloop/issues" }'

# expect <mode> <maxRounds> <autoBudget> <concurrency> <from>
expect() {
  want="{\"mode\":\"$1\",\"from\":\"$5\",\"was\":${6:-null},\"maxRounds\":$2,\"autoBudget\":$3,\"concurrency\":$4}"
  got=$("$BIN/mode") || fail "bin/mode exited $?"
  [ "$got" = "$want" ] || fail "bin/mode on $(tr -d '\n' < .bloop/config.json)
  got  $got
  want $want"
  [ "$("$BIN/mode" --name)" = "$1" ] || fail "bin/mode --name is not $1"
  JSON=$("$BIN/job") || fail "bin/job exited $?"
  printf '%s\n' "$JSON" | grep -qxF "  \"mode\": $want," || fail "bin/job has no mode line $want: $(printf '%s' "$JSON" | grep '"mode"')"
  "$BIN/job" --brief | grep -q " · mode $1\$" || fail "bin/job --brief does not end with mode $1: $("$BIN/job" --brief)"
}

# The three modes, each with its defaults
config "{ \"mode\": \"lite\", $TM }"
expect lite 5 null 1 mode
config "{
  \"mode\": \"standard\",
  $TM
}"
expect standard 3 12 2 mode
config "{ \"mode\": \"strict\", $TM, \"loop\": { \"baseBranch\": \"main\" } }"
expect strict 3 12 2 mode

# An explicit value in loop wins over the mode's default
config "{ \"mode\": \"lite\", $TM, \"loop\": { \"maxRounds\": 2, \"autoBudget\": 40, \"concurrency\": 3 } }"
expect lite 2 40 3 mode

# Nothing set reads as strict
config "{ $TM }"
expect strict 3 12 2 default

# A "mode" inside loop is not the top-level key
config "{ $TM, \"loop\": { \"mode\": \"normal\" } }"
expect strict 3 12 2 default

# A value that is not a mode reads as strict, never looser
config "{ \"mode\": \"fast\", $TM }"
expect strict 3 12 2 invalid '"fast"'

# Older configs still read as the mode they now mean, until bin/doctor --fix
config "{ $TM, \"loop\": { \"trustLevel\": \"supervised\" } }"
expect strict 3 12 2 loop.trustLevel '"supervised"'
config "{ $TM, \"loop\": { \"trustLevel\": \"trusted\" } }"
expect standard 3 12 2 loop.trustLevel '"trusted"'
config "{ $TM, \"loop\": { \"mode\": \"brainrot\", \"trustLevel\": \"supervised\" } }"
expect lite 5 null 1 loop.mode '"brainrot"'

# The top-level key wins over every older one
config "{ \"mode\": \"strict\", $TM, \"loop\": { \"mode\": \"brainrot\", \"trustLevel\": \"autonomous\" } }"
expect strict 3 12 2 mode
exit 0
