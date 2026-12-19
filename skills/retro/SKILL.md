---
name: retro
description: Closes box 6 Deliver by turning what went wrong into a permanent guardrail, using the correction ladder, and records the numbers from bin/metrics. Use after a deploy is healthy, or when the user says retro, what did we learn, close the issue.
---

# retro

Box 6 Deliver, the last step, and the only one whose output changes the next issue.

**Output** `retro.md` · an issue for every problem seen twice · a guardrail that exists · `.bloop/upstream/<id>.md` for a problem whose fix is in the bloop plugin

## Standing rules

1. **A lesson without a change to a file is not a lesson.** Every row names what was added and where
2. **Take the highest rung that genuinely fixes it**, not the easiest one: fix the architecture > add a lint rule or a test > add a skill > leave it to a human
3. **"Leave it to a human" is allowed, and it is a signal when it keeps happening.** It has to be the reason, never the default
4. **Never close the issue while a repeated problem has no issue of its own.** That is the box's gate
5. **Report format**: read `${CLAUDE_PLUGIN_ROOT}/references/report-style.md` before your first report
6. **Language**: talk to the user in the language the user writes in. Everything written to disk is English

## Step 0 · Gather what already happened

Read, in this order, and do not ask the user anything you can read:

| Source | What it tells you |
| --- | --- |
| `build.md`, `## Why the gate missed this` | Every `[must]` the gate let through, and which rung was taken at the time |
| `review/round-*/` | How many rounds, and what each lens found |
| `deliver.md` | Whether the sync conflicted, whether the merge was asked for, whether it was rolled back |
| `intake.md` and `restate.md` | Whether the scope changed after it was confirmed |

```bash
"$CLAUDE_PLUGIN_ROOT/bin/metrics"
```

It reads the issue folders and prints the numbers. **Never count rounds or lead time by hand**, and never estimate a number this prints.

## Step 1 · One row per problem

Copy `templates/retro.md`. The table is the whole point of the file.

| column | What goes in it |
| --- | --- |
| problem | What went wrong, in a sentence a stranger understands |
| times seen | Across issues, not just this one. `bin/metrics` and the other `retro.md` files are how you know |
| fixed at which rung | architecture, type, lint, test, skill, or human |
| what was added | The file and the thing. `OwnedBy<T> in every handler`, not `better validation` |

**Write the change, then put it in the table.** A row describing something you plan to do is a plan, not a guardrail, and the next issue will hit the same problem.

A lesson that is a rule about how code is written, such as "never call the db from a handler", goes through `/bloop:rule`, which picks the strongest tool that can enforce it and proves it bites. Put its id in the row.

A problem the gate could never have caught, such as a product decision, still gets a row saying so at the `human` rung.

## Step 2 · Repeated problems get an issue

Seen twice or more, and the fix is bigger than this session? First, one question:

**Does the fix live in this repo, or in the bloop plugin?** `${CLAUDE_PLUGIN_ROOT}/references/upstream.md` says how to tell.

| The fix is in | What to do |
| --- | --- |
| This repo | `/bloop:backlog`, with `FR: none`, because this came from a retro and not a requirement. Put the id in the table row |
| The plugin | `"$CLAUDE_PLUGIN_ROOT/bin/upstream" <slug>`, which writes `.bloop/upstream/<id>.md`. Fill it in, then put `upstream/<id>` in the table row. **Never open an issue in `.bloop/issues/` for it** |

Set `REPEATS` to the number of such rows. **`bin/job` will not close the issue while one of them has no id.** An `upstream/<id>` counts as an id.

A lesson whose fix is in the plugin, even one seen once, gets an upstream file too. That file is the `what was added` of its row.

## Step 3 · Fix the pictures

`ARCHITECTURE.md` is wrong the moment the code lands and nobody redraws it. So is the Handdraw board, when `handdraw.board` is set in config.

List what changed under `## Diagrams to update`, then make the changes. A list nobody acts on is the same as no list.

## Step 4 · Say what was left undone

Anything this issue chose not to do goes under `## What was left undone`, with the reason. Silence reads as completeness to whoever opens this next.

## Step 5 · Close it

| Where the issues live | How it closes |
| --- | --- |
| `local` | The files are the record. Archive the folder, below |
| A provider | Close it there, then say what you closed and where |

Run `bin/job <issue-id>` one last time. It reports `done` when `retro.md` exists and every `REPEATS` row carries an issue id.

### Refresh the product docs first

When the project has product docs, their capabilities, journeys and changelog just changed. Rewrite only the blocks a script owns:

```bash
"$CLAUDE_PLUGIN_ROOT/bin/docs"
```

It exits 1 with "does not exist yet" on a project without docs. That is not a failure: say nothing and carry on. When it names files it refreshed, say which ones, and that they wait to be committed with the next change. Never commit them to the base branch yourself.

Run it before archiving. `bin/status` reads the archive too, so the order does not change the result, but a refresh that fails should be seen while the issue is still open.

### Archive the folder

Once `bin/job` says `done`, move the folder out of the open issues:

```bash
"$CLAUDE_PLUGIN_ROOT/bin/archive" <issue-id>
"$CLAUDE_PLUGIN_ROOT/bin/archive" <issue-id> --apply
```

The first call changes nothing and says what would happen. The second moves the folder to the archive, in a commit that holds only the move. What box 6 wrote after the merge, such as `deliver.md` and this `retro.md`, gets a `chore(bloop): record` commit of its own just before it.

It refuses in these cases. Report the reason and leave the folder where it is:

* Not in the main checkout, or not on `loop.baseBranch`. A folder moved on a branch conflicts with the same folder on the base
* The state is not `done`, `rejected`, or `rolled-back` with a `retro.md`
* A worktree for the issue still exists
* Something else is staged
* The archive already holds a folder with that id

**Never move the folder by hand.** The checks above are the reason the script exists.

A rejected issue can be archived the same way, at any time, without a retro.

**Box 6 Deliver · done** `<issue-id>` · `<n>` lessons · `<n>` became guardrails

| Group | What you got |
| --- | --- |
| Guardrails | `<what was added, per rung>` |
| Follow-ups | `<n>` issues opened for repeated problems |
| Record | `retro.md` |
| Numbers | lead time `<n>` days · `<n>` review rounds · `<n>` gate misses |
