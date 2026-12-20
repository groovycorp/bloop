# Pushing the branch, opening the draft PR, marking it ready and pushing after a
# sync are never questions, in any mode. The skills that do them say they just
# happen, and modes.md no longer lists them as questions a mode answers.
. "$(dirname "$0")/lib.sh"

R=$CLAUDE_PLUGIN_ROOT
for f in skills/build/SKILL.md skills/review/SKILL.md skills/deliver/SKILL.md skills/auto/SKILL.md \
         references/modes.md templates/auto.md skills/guardrails/SKILL.md; do
  for q in 'Never push or open a PR without asking' 'Ask the user before pushing' \
           'Never mark a PR ready without asking' 'ask before marking the PR ready' 'Ask before this one' \
           'Push the branch and open the draft PR |' 'Mark the PR ready |' 'Push the synced branch' \
           'Push the branch and open a draft PR?' 'Mark the PR ready?' 'routine git questions' \
           'is asked about first'; do
    lacks "$R/$f" "$q"
  done
done

has "$R/references/modes.md" '## Git housekeeping is never a question'
has "$R/references/modes.md" '`strict` included, these just happen'
has "$R/skills/build/SKILL.md" 'Push the branch and open a **draft** PR. Both just happen, in every mode'
has "$R/skills/review/SKILL.md" '**`APPROVE`** · take the PR out of draft'
has "$R/skills/deliver/SKILL.md" '**This push is not a question**, in any mode'
has "$R/skills/auto/SKILL.md" 'are never questions, in any mode'
has "$R/skills/guardrails/SKILL.md" 'just happen. None of them is a question'
exit 0
