# bin/doctor reports an older config that sets the mode through loop.trustLevel
# or loop.mode, --dry-run shows the rewrite and writes nothing, and --fix
# rewrites it to the top-level "mode" with every other key kept.
. "$(dirname "$0")/lib.sh"

fixture

# old <loop pairs> <mode it becomes> <the change lines, joined with " · ">
old() {
  pairs=$1; want=$2; change=$3
  cat > .bloop/config.json <<EOF
{
  "taskManagement": { "provider": "local", "issuesDir": ".bloop/issues" },
  "loop": {
    "maxRounds": 4,
$pairs
    "autoBudget": 20
  },
  "deliver": { "sync": "rebase" }
}
EOF
  BEFORE=$(cksum < .bloop/config.json)
  label="loop {$(printf '%s' "$pairs" | tr -d ' \n')}"

  # The check names the exact change
  "$BIN/doctor" --offline > "$FIX/.json" 2>/dev/null
  has "$FIX/.json" "\"id\":\"modeMigration\",\"level\":\"warn\""
  has "$FIX/.json" "It still reads as mode $want. The change: $change"
  has "$FIX/.json" 'A person runs bin/doctor --fix'

  # --dry-run prints the change and the diff, and the file stays byte for byte
  "$BIN/doctor" --dry-run > "$FIX/.out" || fail "$label: --dry-run exited $?"
  has "$FIX/.out" "\"mode\": \"$want\" added at the top level"
  has "$FIX/.out" '+  "mode": "'"$want"'",'
  has "$FIX/.out" 'Nothing was written.'
  [ "$(cksum < .bloop/config.json)" = "$BEFORE" ] || fail "$label: --dry-run changed the file"

  # --fix rewrites it, and bin/mode now reads the new key
  "$BIN/doctor" --fix > "$FIX/.out" || fail "$label: --fix exited $?"
  has "$FIX/.out" 'bloop doctor --fix: rewrote .bloop/config.json'
  [ "$("$BIN/mode" --name)" = "$want" ] || fail "$label: reads as $("$BIN/mode" --name) after --fix, want $want"
  "$BIN/mode" | grep -q '"from":"mode"' || fail "$label: bin/mode does not read the top-level key: $("$BIN/mode")"
  lacks .bloop/config.json trustLevel
  lacks .bloop/config.json brainrot
  has .bloop/config.json '  "mode": "'"$want"'",'
  has .bloop/config.json '"maxRounds": 4,'
  has .bloop/config.json '"autoBudget": 20'
  has .bloop/config.json '"deliver": { "sync": "rebase" }'
  if command -v python3 >/dev/null 2>&1; then
    python3 -c 'import json,sys; json.load(open(sys.argv[1]))' .bloop/config.json 2>/dev/null \
      || fail "$label: --fix wrote JSON that does not parse: $(cat .bloop/config.json)"
  fi

  # Nothing left to do, and the check is gone
  "$BIN/doctor" --fix | grep -q 'already uses "mode" ('"$want"'), nothing to migrate' || fail "$label: a second --fix did something"
  "$BIN/doctor" --offline > "$FIX/.json" 2>/dev/null
  lacks "$FIX/.json" modeMigration
  has "$FIX/.json" "\"id\":\"mode\",\"level\":\"ok\",\"message\":\"mode is $want\""
}

old '    "trustLevel": "supervised",' strict 'loop.trustLevel '"'"'supervised'"'"' removed · '"'"'mode'"'"': '"'"'strict'"'"' added at the top level'
old '    "trustLevel": "review-before-merge",' strict 'loop.trustLevel '"'"'review-before-merge'"'"' removed · '"'"'mode'"'"': '"'"'strict'"'"' added at the top level'
old '    "trustLevel": "trusted",' standard 'loop.trustLevel '"'"'trusted'"'"' removed · '"'"'mode'"'"': '"'"'standard'"'"' added at the top level'
old '    "trustLevel": "autonomous",' standard 'loop.trustLevel '"'"'autonomous'"'"' removed · '"'"'mode'"'"': '"'"'standard'"'"' added at the top level'
old '    "trustLevel": "merge-then-review",' standard 'loop.trustLevel '"'"'merge-then-review'"'"' removed · '"'"'mode'"'"': '"'"'standard'"'"' added at the top level'
old '    "mode": "brainrot",' lite 'loop.mode '"'"'brainrot'"'"' removed · '"'"'mode'"'"': '"'"'lite'"'"' added at the top level'
old '    "trustLevel": "supervised",
    "mode": "brainrot",' lite 'loop.trustLevel '"'"'supervised'"'"' removed · loop.mode '"'"'brainrot'"'"' removed · '"'"'mode'"'"': '"'"'lite'"'"' added at the top level'

# A config on one line, with trustLevel last in loop, rewrites to valid JSON too
printf '{"loop":{"maxRounds":3,"trustLevel":"trusted"},"taskManagement":{"provider":"local"}}' > .bloop/config.json
"$BIN/doctor" --fix >/dev/null || fail "one-line config: --fix exited $?"
[ "$("$BIN/mode" --name)" = standard ] || fail "one-line config reads as $("$BIN/mode" --name)"
has .bloop/config.json '"loop":{"maxRounds":3}'

# A mode already at the top level wins, and --fix only takes out the stale key
printf '{\n  "mode": "lite",\n  "loop": { "trustLevel": "supervised", "maxRounds": 3 }\n}\n' > .bloop/config.json
"$BIN/doctor" --offline > "$FIX/.json" 2>/dev/null
has "$FIX/.json" '"id":"modeMigration","level":"info"'
"$BIN/doctor" --fix >/dev/null || fail "stale key: --fix exited $?"
[ "$(grep -c '"mode"' .bloop/config.json)" = 1 ] || fail "stale key: mode appears twice: $(cat .bloop/config.json)"
[ "$("$BIN/mode" --name)" = lite ] || fail "stale key: the top-level lite was lost"
lacks .bloop/config.json trustLevel

# A value that is not a mode is never rewritten over
printf '{ "mode": "fast", "loop": { "trustLevel": "trusted" } }\n' > .bloop/config.json
BEFORE=$(cksum < .bloop/config.json)
if "$BIN/doctor" --fix >/dev/null 2>&1; then fail 'an invalid mode was rewritten'; fi
[ "$(cksum < .bloop/config.json)" = "$BEFORE" ] || fail 'an invalid mode changed the file'
exit 0
