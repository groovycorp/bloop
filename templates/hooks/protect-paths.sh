#!/bin/sh
# PreToolUse hook for Write and Edit. Blocks changes to protected paths unless a
# person granted that write with /bloop:sign <issue-id> write <path>. Reads only
# local files and never reaches the network.
set -u
set -f

# bloop:managed protect-paths
PROTECTED='openapi.yaml */openapi.yaml */migrations/* migrations/* *.gen.* .bloop/config.json'
# bloop:end protect-paths

# Never grantable: these hold the signatures themselves
SEALED='.bloop/grants.tsv .bloop/issues/*/signatures.md .bloop/archive/*/signatures.md'

INPUT=$(cat)
FILE=$(printf '%s' "$INPUT" | tr -d '\n' | sed -n 's/.*"file_path"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')
[ -n "$FILE" ] || exit 0

DIR=$(dirname -- "$FILE")
while [ ! -d "$DIR" ]; do DIR=$(dirname -- "$DIR"); done
TOP=$(git -C "$DIR" rev-parse --show-toplevel 2>/dev/null) || exit 0
case "$FILE" in
  /*) REL=${FILE#"$TOP"/} ;;
  *)  REL=$FILE ;;
esac
ROOT=$(git -C "$TOP" worktree list --porcelain 2>/dev/null | sed -n '1s/^worktree //p')
[ -n "$ROOT" ] || ROOT=$TOP

for p in $SEALED; do
  case "$REL" in $p)
    printf 'bloop: %s holds signatures. Only bin/sign writes it, through /bloop:sign\n' "$REL" >&2
    exit 2 ;;
  esac
done

hit=0
for p in $PROTECTED; do
  case "$REL" in $p) hit=1 ;; esac
done
[ "$hit" = 1 ] || exit 0

# A worktree under .worktrees/<issue-id> belongs to that issue
ISSUE=''
case "$TOP" in "$ROOT"/.worktrees/*) ISSUE=${TOP#"$ROOT"/.worktrees/} ;; esac

NOW=$(date -u +%s)
if [ -n "$ISSUE" ] && [ -f "$ROOT/.bloop/grants.tsv" ]; then
  while IFS='	' read -r gp gi gu gn; do
    [ "$gi" = "$ISSUE" ] || continue
    [ "$gu" -gt "$NOW" ] 2>/dev/null || continue
    case "$REL" in $gp) exit 0 ;; esac
  done < "$ROOT/.bloop/grants.tsv"
fi

printf 'bloop: %s is protected.\n' "$REL" >&2
if [ -n "$ISSUE" ]; then
  printf 'Stop and ask the person. If they agree, they type: /bloop:sign %s write %s\n' "$ISSUE" "$REL" >&2
else
  printf 'A grant works only inside an issue worktree, .worktrees/<issue-id>\n' >&2
fi
exit 2
