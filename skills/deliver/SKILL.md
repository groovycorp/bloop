---
name: deliver
description: Box 6 Deliver. Syncs with the base, re-gates, merges when the mode allows, hands off the deploy. Use for ship it, merge it, deliver.
---

# deliver

Box 6 Deliver, the first half. You take an approved issue from a green review to a commit on the base branch.

**Output** `deliver.md` at `STATUS: MERGED` or `DEPLOYED` · a commit on the base branch · a handoff to `/bloop:watch`

## Standing rules

1. **The gate runs again after the sync, never before it.** The base moved while review was happening. A gate that passed on the old base proves nothing about the new one
2. **Never force-push the base branch.** A rebase force-pushes the issue's own branch and nothing else
3. **Never deploy or roll back without the user saying so in this session.** Not in any `mode`. `deliver.deployCommand` records the command. It does not grant permission
4. **Never write `APPROVED-BY` and never change `mode`.** Those are a person's, the same rule as `CONFIRMED`. A person writes `APPROVED-BY` by typing `/bloop:sign <issue-id> merge`. The one exception is `bin/sign --as lite`, below
5. **Issue files live in the main checkout only.** Find the folder with `"$CLAUDE_PLUGIN_ROOT/bin/job" --dir <issue-id>`, which prints an absolute path, and write there even while you work in a worktree. A file written into the worktree's own `.bloop/` is invisible to `bin/job`, the board and `/bloop:auto`. `bin/record` copies the folder onto the issue's branch, and `bin/ship` runs it before every push and merge, so the PR carries its own record. Never copy or commit the folder by hand.
6. **Report format**: read `${CLAUDE_PLUGIN_ROOT}/references/report-style.md` before your first report
7. **Language**: talk to the user in the language the user writes in. Everything written to disk is English

## Who owns which part of `deliver.md`

| Part | Owner |
| --- | --- |
| The header lines, `## The run`, `## Why this merged without asking` | this skill |
| `## Watch after deploy`, `## What a rollback would take` | this skill, copied from `decision.md` before the merge |
| `STATUS: HEALTHY` or `ROLLED-BACK`, and `ROLLED-BACK-AT` | `watch` |

## Step 0 · Detect

```bash
"$CLAUDE_PLUGIN_ROOT/bin/job" <issue-id>
```

| What you find | What to do |
| --- | --- |
| `state` is not `approved` | Box 5 Review is unfinished. Say what is missing, then stop |
| `approved` with no `decision.md` | Mode `lite`, where the lenses passing is the decision and no approver runs. Carry on |
| `state` is `escalated` | A human has to sign `decision.md`. Say so, then stop. **Never sign it**. The one exception is mode `lite`, when `/bloop:auto` passes `mode lite answers: merge`: go on, and step 2 says how |
| `deliver.md` already exists | Continue from its `STATUS`. Do not start the run over |

## Step 1 · Sync and re-gate

```bash
"$CLAUDE_PLUGIN_ROOT/bin/ship" <issue-id>
```

This is local only. It first records the issue folder onto the branch with `bin/record`, so the PR holds every file box 5 Review added. It refuses a dirty worktree, catches the branch up with the base the way `deliver.sync` says, and runs `bin/gate --e2e` inside the worktree. Read its JSON, not its sentences.

| In the JSON | What it means |
| --- | --- |
| `synced: false` | The sync was aborted and the worktree is untouched. `conflicts` says how many files. **A person resolves this**, so report it and stop |
| `gate` is not `0` | The base broke this branch. Back to box 4 Build, which already knows how to record why |
| `synced: true` and `gate: 0` | Carry on |

Copy `templates/deliver.md`, set `STATUS: GATED`, and fill the first two rows of `## The run` with what actually ran.

**Before going further, copy `## Watch after deploy` out of `decision.md`** and write `## What a rollback would take`. In `lite` there is no `decision.md`: write `## Watch after deploy` yourself from `spec.md`'s `## Acceptance criteria` and what the lenses named. Both belong here while there is still time to think. After a bad deploy nobody writes a careful list.

An empty rollback section means nobody knows how to undo this. Say that to the user in one sentence rather than leaving the heading blank.

## Step 2 · May this merge without asking?

The project's mode decides, read with `"$CLAUDE_PLUGIN_ROOT/bin/mode" --name`. `${CLAUDE_PLUGIN_ROOT}/references/modes.md` is the table.

| Mode | Merges without asking when |
| --- | --- |
| `strict` | Never. Every merge waits for a person, who types `/bloop:sign <issue-id> merge`. `bin/ship` refuses an unsigned `decision.md` in `strict`, chat yes or not |
| `standard` | All four conditions below hold |
| `lite` | The gate passed after the sync, and box 5 Review's lenses passed: `reviewer-code`, and `reviewer-security` when `SURFACES` names security. No approver. Nothing else |

The four conditions of `standard`:

| Condition | Where you check it |
| --- | --- |
| `RISK` is `low` or `medium`, and a level `deliver.autoMerge` allows | `intake.md`, and the config |
| The gate passed **after** the sync | the `gate` field from step 1 |
| The approver decided `APPROVE`, not `ESCALATE` | `decision.md` |
| Every protected path the change touches is listed under `## Protected paths to be written` in the brief a person signed with `go` | `spec.md` and `brief.md`, against the `bloop:managed protect-paths` block of `.claude/hooks/protect-paths.sh` |

**In `standard` and `strict`, `RISK: high` is refused whatever the config says.** It is a floor, not a setting. Only `lite` merges it, with a notice.

**In `lite`**, merge with `"$CLAUDE_PLUGIN_ROOT/bin/ship" --merge <issue-id>` when `/bloop:auto` passes `mode lite answers: merge`. With no `decision.md`, `bin/ship` asks `bin/job` whether the lenses passed and refuses otherwise. A `decision.md` that says `ESCALATE` comes only from before the project moved to `lite`: merge that one with `"$CLAUDE_PLUGIN_ROOT/bin/sign" <issue-id> merge --as lite`, which signs it for the mode. `RISK: high` and an escalation each get a notice in `auto.md`. Write `merged in mode lite` under `## Why this merged without asking`.

`"$CLAUDE_PLUGIN_ROOT/bin/trust"` is advice about the mode, never a condition here.

Write the answers into `## Why this merged without asking`. On a no, that heading comes out and the reason goes in the report instead.

## Step 3 · Push, then merge

The push is housekeeping and the merge is a decision, so they are separate calls.

```bash
"$CLAUDE_PLUGIN_ROOT/bin/ship" <issue-id> --push
```

**This push is not a question**, in any mode: it just happens, as `## Git housekeeping is never a question` in `references/modes.md` says. Say in the report which branch, how many commits, and, when `deliver.sync` is `rebase`, that the push rewrote the branch and detached any open review comments from their commits. If the PR had unresolved comments, name them in the report.

```bash
"$CLAUDE_PLUGIN_ROOT/bin/ship" --merge <issue-id>
```

**Write it exactly like this**, `--merge` before the id. The allow rule below matches that text and no other.

When step 2 says this merges without asking, run it and report. Otherwise name the condition that failed in one sentence, and look in the project's `.claude/settings.json` for this string in `permissions.allow`, which `guardrails` adds only after a person said yes to it:

```
Bash("$CLAUDE_PLUGIN_ROOT/bin/ship" --merge *)
```

| What you find | What to do |
| --- | --- |
| The mode is `strict` | Do not ask for a yes in chat. Tell the person to type `/bloop:sign <issue-id> merge`, which signs `decision.md` and runs the merge. Stop there |
| The mode is `standard`, the rule is there, `decision.md` says `APPROVE`, and a person is in this session | Ask them whether to merge. On a yes in this session, run the command above, and write their words and their name in the merge row of `## The run`. On a no, stop |
| `decision.md` says `ESCALATE` | Tell the person to type `/bloop:sign <issue-id> merge`, which signs `decision.md` and runs the merge. `bin/ship` refuses an unsigned escalation, chat yes or not. Stop there |
| No rule, or nobody to ask, as in a `/bloop:auto --all` run | Do not ask for a yes in chat: without the rule the session's permission check can refuse `--merge` after one. Tell the person to type `/bloop:sign <issue-id> merge`, which signs `decision.md` and runs the merge with their permission. Stop there |

When `signatures.md` already has a `merged` line from `/bloop:sign`, the merge happened. Do not run `--merge` again. Read the merge commit from the base branch, set the three lines below, and go on to step 4.

It uses `gh pr merge` with `git.mergeStyle` when there is an origin and `gh` is installed, and merges locally with `--no-ff` otherwise. Either way it then brings the base branch in the main checkout up to date with `bin/record --settle`: git refuses to pull over the untracked issue folder, so that script sets it aside and puts it back. `settled: false` in the JSON means the merge landed but the main checkout is behind. Say so, and give the person `bin/record <issue-id> --settle`. A local merge is a normal outcome on a project with no remote, not a fallback to apologise for.

On success, set `STATUS: MERGED`, `MERGE: <short sha>` and `MERGED-AT: <YYYY-MM-DD>`.

### Fuzz what just merged, when the config says so

```bash
"$CLAUDE_PLUGIN_ROOT/bin/fuzz-due" --merged <issue-id>
```

`due: true` means `fuzz.autoRun.afterMerge` names this issue's `RISK`, or enough issues have merged since the last run. Start `/bloop:fuzz-swarm` with that JSON. It only opens issues, so it needs no one's yes. When `/bloop:auto` is driving this run, skip this: it checks the same thing itself, where fuzzing can start the workers it needs.

## Step 4 · The deploy is somebody else's job

| `deliver.deployCommand` | What you do |
| --- | --- |
| `null`, the normal case | Nothing. CI ships on merge. Find the run, link it, and write that row in `## The run` |
| A command | **Show it in full and ask.** On a yes, run it. On a no, say the issue is merged but not shipped, and stop |

Set `DEPLOYED-AT` and `DEPLOYED-BY` only once something really shipped. `DEPLOYED-BY` carries the name of whoever said yes, or `ci` when CI did it on merge. **Never write your own name there.**

With no deploy at all, `STATUS` stays `MERGED`. That is an honest end state, not an unfinished one.

### Refresh the product docs

The capabilities, journeys and changelog just changed. Follow `${CLAUDE_PLUGIN_ROOT}/references/product-docs.md`:

| What you find | What to do |
| --- | --- |
| No `ARCHITECTURE.md` | Skip it and say nothing |
| No `docs/product/`, or a page it gives you is missing, such as the guide for a journey this merge made live | **Write** those pages |
| Anything else | **Refresh**: `"$CLAUDE_PLUGIN_ROOT/bin/docs"`, then `bin/docs --check` |

Say which files changed, and that they wait to be committed with the next change. Never commit them to the base branch yourself.

Run it after the merge and again after a deploy, because each one moves a capability: merged first, live after.

## Step 5 · Clean up the worktree

Ask before removing `.worktrees/<issue-id>`. A merged branch still holds the only copy of anything that was never committed, and the user may want to look first.

## Step 6 · Leaving the box

Run `bin/job <issue-id>` again, then hand over.

```
/bloop:watch <issue-id>
```

Say in one line that nothing is finished until `watch` has seen production behave and `retro` has turned the lessons into guardrails.

**Box 6 Deliver · merged** `<issue-id>` · `<short sha>` · `RISK: <level>`

| Group | What you got |
| --- | --- |
| Commit | `<sha>` on `<base>`, `<style>` merge |
| Record | `deliver.md` at `STATUS: <status>` |
| Next | `/bloop:watch <issue-id>` |
