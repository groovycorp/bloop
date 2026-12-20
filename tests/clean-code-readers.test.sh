# build writes code against references/clean-code.md as well as code-rules.md,
# and reviewer-code reads it too: the rows a reviewer owns are its job, it takes
# the severity from the row, and it marks each finding with the rule's group.
. "$(dirname "$0")/lib.sh"

B="$CLAUDE_PLUGIN_ROOT/skills/build/SKILL.md"
A="$CLAUDE_PLUGIN_ROOT/agents/reviewer-code.md"

has "$B" '`${CLAUDE_PLUGIN_ROOT}/references/code-rules.md` and `${CLAUDE_PLUGIN_ROOT}/references/clean-code.md` in full'
has "$B" 'following `code-rules.md` and `clean-code.md`'
has "$B" 'call `clean-code` first, then commit'

has "$A" '`${CLAUDE_PLUGIN_ROOT}/references/clean-code.md`'
has "$A" 'Rows marked `reviewer` or `both` are yours'
has "$A" 'Take the severity from the row'
has "$A" 'gate missed this'
has "$A" 'I/O · no timeout'
