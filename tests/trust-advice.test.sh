# bin/trust advises on the mode and is never a gate: it exits 0 whatever the
# revert rate says. bin/sign signs for a run as mode lite, and refuses the
# older names brainrot and bypass, whose commands are gone.
. "$(dirname "$0")/lib.sh"

fixture
git checkout -q -b main
# land <days ago> <subject>: one commit on main, dated that many days back.
# Oldest first, so the history reads in date order as git log --since expects
land() {
  d=$(date -u -r $(( $(date +%s) - $1 * 86400 )) '+%Y-%m-%dT12:00:00Z' 2>/dev/null \
    || date -u -d "@$(( $(date +%s) - $1 * 86400 ))" '+%Y-%m-%dT12:00:00Z')
  GIT_AUTHOR_DATE=$d GIT_COMMITTER_DATE=$d git commit -q --allow-empty -m "$2"
}
config() { printf '{ "mode": "%s", "taskManagement": { "provider": "local", "issuesDir": ".bloop/issues" } }\n' "$1" > .bloop/config.json; }

# Too few landings: no suggestion either way, still exit 0
land 55 'feat: one'
config strict
OUT=$("$BIN/trust" 2>/dev/null) || fail "bin/trust exited $? with too few landings"
printf '%s' "$OUT" | grep -q '"mode":"strict"' || fail "no mode in $OUT"
printf '%s' "$OUT" | grep -q '"suggest":null' || fail "suggested something on one landing: $OUT"

# Two quiet windows on a strict project: the evidence supports standard
for n in 50 47 44 41 38 35; do land $n "feat: older $n"; done
for n in 12 10 8 6 4 2; do land $n "feat: recent $n"; done
OUT=$("$BIN/trust" 2>/dev/null) || fail "bin/trust exited $? on a quiet history"
printf '%s' "$OUT" | grep -q '"stable":true,"suggest":"standard"' || fail "a quiet strict project was not advised standard: $OUT"
"$BIN/doctor" --offline > "$FIX/.json" 2>/dev/null
has "$FIX/.json" '"id":"trust","level":"info","message":"bin/trust advises: both windows have few reverts'
has "$FIX/.json" 'A person may set mode to standard'
[ "$("$BIN/mode" --name)" = strict ] || fail 'advice changed the mode'

# Reverts over the ceiling on a standard project: advice to go back, still exit 0
config standard
land 1 'Revert "feat: recent 2"'
land 1 'Revert "feat: recent 4"'
OUT=$("$BIN/trust" 2>/dev/null) || fail "bin/trust exited $? with reverts over the ceiling, so it is still a gate"
printf '%s' "$OUT" | grep -q '"suggest":"strict"' || fail "reverts over the ceiling were not advised strict: $OUT"

# The old --for flag is gone
if "$BIN/trust" --for autonomous >/dev/null 2>&1; then fail 'bin/trust still takes --for'; fi

# bin/sign --as lite names the mode. The old names are refused
mkdir -p .bloop/issues/2026-01-01-x
printf 'CONFIRMED: no\n\n# X\n' > .bloop/issues/2026-01-01-x/restate.md
for old in bypass brainrot; do
  if "$BIN/sign" 2026-01-01-x restate --as $old >/dev/null 2>&1; then fail "bin/sign took --as $old"; fi
done
lacks .bloop/issues/2026-01-01-x/restate.md 'CONFIRMED-BY'
"$BIN/sign" 2026-01-01-x restate --as lite >/dev/null || fail "bin/sign --as lite exited $?"
has .bloop/issues/2026-01-01-x/restate.md 'CONFIRMED-BY: mode lite, run by test'
has .bloop/issues/2026-01-01-x/signatures.md 'mode lite, run by test'
if "$BIN/sign" 2026-01-01-x restate --as standard >/dev/null 2>&1; then fail 'bin/sign took --as standard'; fi
exit 0
