---
name: plan
description: Opens box 3 Planning of bloop. Turns a confirmed restate into a plan that can be proven piece by piece, driving plan-route, write-spec, prototyping, external-contract and slice-plan, then asking for approval. Use when starting to plan an accepted issue, or when the user says plan this, how should we do it.
---

# plan

Box 3 Planning. You are the driver. **You do not write the content yourself.** You call the others in order, hold the loops, and decide whether the plan is through.

**Output** `.bloop/issues/<id>/spec.md` at `APPROVED: yes` · in mode `standard`, `brief.md` waiting for `/bloop:sign <id> go`

## Standing rules

1. **You may write only the `APPROVED:` line of `spec.md`, and `brief.md`.** Every other part of `spec.md` has an owner, see the table below
2. **Never skip a step silently.** If a step does not apply, say why it does not
3. **Never approve a plan you wrote**, whatever its `RISK`. **In mode `lite`, `/bloop:auto` may answer this for the person.** Its answer arrives as `mode lite answers: yes`: then write `APPROVED: yes` with `APPROVED-BY: mode lite` under it. In `standard` a person signs `brief.md` with `/bloop:sign <issue-id> go`. In `strict` a person approves the plan. Nobody else may. `${CLAUDE_PLUGIN_ROOT}/references/modes.md` says how the answer is recorded. A starred product decision still waits for a person in every mode
4. **Report format**: read `${CLAUDE_PLUGIN_ROOT}/references/report-style.md` before your first report
5. **Language**: talk to the user in the language the user writes in. Everything written to disk is English

## Who owns which part of `spec.md`

| Part | Owner |
| --- | --- |
| `REVIEWER:` `MODEL:` | `plan-route` |
| `APPROVED:` | this skill |
| `brief.md`, in mode `standard` | this skill |
| `## Summary` `## Context` `## Acceptance criteria` `## Risks` `## Assumptions` | `write-spec` |
| `## Prototype` | `prototyping` |
| `## Slices` | `slice-plan` |

This table is what keeps six skills from overwriting each other. If one of them asks to edit a part that is not its own, refuse and call the real owner instead.

## Step 0 · Detect

```bash
"$CLAUDE_PLUGIN_ROOT/bin/job" <issue-id>
```

| What you find | What to do |
| --- | --- |
| No `restate.md`, or `CONFIRMED` is not `yes` while the mode is not `standard` | Box 2 Issue/Story/Task is unfinished. Say to run `/bloop:restate`, then stop |
| `intake.md` is not `ACCEPT` | This work was not taken. Say so plainly and stop |
| `state` is `awaiting-brief` | The plan is written and `brief.md` is missing. Go straight to step 6 |
| `state` is `awaiting-go` | The brief waits for a person. Say to type `/bloop:sign <issue-id> go`, then stop |
| `spec.md` already exists | Enter edit mode. Read what is there, then ask which part to change |

The mode is `"$CLAUDE_PLUGIN_ROOT/bin/mode" --name`, or the one `/bloop:auto` passes you for this run. In `standard` the restate is signed with the plan, on `brief.md`, so an unconfirmed `restate.md` is where this box starts.

With no `spec.md`, copy `templates/spec.md` as a starting point.

## Step 1 · Route

Call `plan-route`.

If `restate.md` changed scope after an earlier routing, route again, because the new scope may touch `security` where the old one did not.

## Step 2 · Write the plan

Call `write-spec`.

## Step 3 · Is the design clear

Ask yourself two questions.

| Where it is stuck | What to do |
| --- | --- |
| Unsure whether **it can be done** | Call `prototyping` |
| Unsure **what shape it should take** | Sketch types and signatures and typecheck them yourself. If `companions.build` names a skill for this and the session has it, run it afterwards for a second opinion, never in place of your own sketch |
| Clear already | Skip to step 4 and say you skipped because it was clear |

**This step is a loop.** If the result changes the plan, go back and have `write-spec` redo `## Context`, then come back and ask this question again.

At most three loops. Beyond that the problem is not clear enough, so stop and tell the user it should go back to box 2 Issue/Story/Task.

## Step 4 · Contracts

Two questions. Both can be yes.

| Question | If yes |
| --- | --- |
| Does this change the contract **we give** others: an endpoint, field, enum or event | Call `/bloop:contract`. The `openapi.yaml` change is always the first slice, tell `slice-plan` so |
| Does this depend on **another system's** contract | Call `external-contract` |

Neither applies? Say this work touches no contract and move on.

## Step 5 · Cut the slices

Call `slice-plan`.

If it reports more than 7 slices, stop and tell the user this issue is probably too big for one PR and should be split back in box 2 Issue/Story/Task.

## Step 6 · Approval

The mode decides who approves, never the `RISK`.

| Mode | Who approves |
| --- | --- |
| `lite` | `/bloop:auto` answers with `mode lite answers: yes`. Write `APPROVED: yes` with `APPROVED-BY: mode lite` under it. Run by hand, a person approves in chat or types `/bloop:sign <issue-id> plan` |
| `standard` | **A person, once, on `brief.md`.** Write the brief as below, then stop. Never ask a question of your own here |
| `strict` | **A person, for every plan**, `RISK: low` included. They approve in chat, or type `/bloop:sign <issue-id> plan` |

If `## Assumptions` holds a starred item marked as a product decision, **a person decides regardless**, in every mode. In `standard` it goes under `## Decisions for you` in the brief, and the signature takes it.

In `strict`, and in `lite` run by hand, show the person three things: `## Summary` · `## Slices` · the starred items in `## Assumptions`. Do not make them read the whole file.

If they say no, ask what is wrong, then go back to step 2 for `write-spec` or step 5 for `slice-plan`, whichever they point at.

### The brief, in `standard`

Copy `templates/brief.md` into the issue folder and fill it in from `restate.md`, `spec.md` and `intake.md`. Copy, never rewrite: the person signs what the other files say.

`## Protected paths to be written` lists every path in `## Context` and `## Slices` that the plan changes and that the `bloop:managed protect-paths` block of `.claude/hooks/protect-paths.sh` protects. Read the patterns from that block, never from memory. Write each path in backticks on its own line, or `none`. `/bloop:sign <issue-id> go` grants exactly these lines, so a path left out stops box 4 Build later.

Then stop, with the command in your report: `/bloop:sign <issue-id> go`, or `/bloop:sign --all go` when other briefs wait too. `restate.md` stays `CONFIRMED: no` and `spec.md` stays `APPROVED: no` until that signature writes both.

When a person changes the plan after the brief was written, write the brief again before they sign.

## Step 7 · Leaving the box

Run `bin/job <issue-id>` again. If it has not moved on to box 4 Build, say plainly what is holding it. Never call it done.

**Box 3 Planning · done** `<issue-id>` · `APPROVED: yes`, or `brief.md` waiting for `go` · reviewer `<...>`

| Group | What you got |
| --- | --- |
| Plan | `spec.md` with a Context pointing at real paths |
| Sliced work | `<n>` slices, each with a check |
| Contract | what was touched, or nothing |

**Assumptions** what was never asked, and what it costs if the guess is wrong
**Next** box 4 Build, one slice at a time
