---
name: plan
description: Box 3 Planning. Turns a confirmed restate into spec.md, a plan proven slice by slice, and gets it approved. Use for plan this, how should we do it.
---

# plan

Box 3 Planning. You are the driver. **Each step has its own file** in `${CLAUDE_PLUGIN_ROOT}/skills/plan/references/`. Read a step's file when that step starts, follow it exactly, and write only the part of `spec.md` it owns. You hold the loops and decide whether the plan is through.

**Output** `.bloop/issues/<id>/spec.md` at `APPROVED: yes` · in mode `standard`, `brief.md` waiting for `/bloop:sign <id> go`

## Standing rules

1. **Write each part of `spec.md` only in the step that owns it**, see the table below. This file itself owns only the `APPROVED:` line and `brief.md`
2. **Never skip a step silently.** If a step does not apply, say why it does not
3. **Never approve a plan you wrote**, whatever its `RISK`. **In mode `lite`, `/bloop:auto` may answer this for the person.** Its answer arrives as `mode lite answers: yes`: then write `APPROVED: yes` with `APPROVED-BY: mode lite` under it. In `standard` a person signs `brief.md` with `/bloop:sign <issue-id> go`. In `strict` a person approves the plan. Nobody else may. `${CLAUDE_PLUGIN_ROOT}/references/modes.md` says how the answer is recorded. A starred product decision still waits for a person in every mode
4. **Report format**: read `${CLAUDE_PLUGIN_ROOT}/references/report-style.md` before your first report
5. **Language**: talk to the user in the language the user writes in. Everything written to disk is English

## Who owns which part of `spec.md`

| Part | Owner, in `references/` |
| --- | --- |
| `REVIEWER:` `MODEL:` | `plan-route.md`, step 1 |
| `## Summary` `## Context` `## Acceptance criteria` `## Risks` `## Assumptions` | `write-spec.md`, step 2 |
| `## Prototype` | `prototyping.md`, step 3 |
| `docs/external/<name>/` | `external-contract.md`, step 4 |
| `## Slices` | `slice-plan.md`, step 5 |
| `APPROVED:` | this file, step 6 |
| `brief.md`, in mode `standard` | this file, step 6 |

This table keeps the steps from overwriting each other. Write a part only during the step that owns it. A step that wants another part changed goes back to that part's step.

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

The mode is `"$CLAUDE_PLUGIN_ROOT/bin/mode" --name`. In `standard` the restate is signed with the plan, on `brief.md`, so an unconfirmed `restate.md` is where this box starts.

With no `spec.md`, copy `templates/spec.md` as a starting point.

## Step 1 · Route

Read `${CLAUDE_PLUGIN_ROOT}/skills/plan/references/plan-route.md` and follow it.

If `restate.md` changed scope after an earlier routing, route again, because the new scope may touch `security` where the old one did not.

## Step 2 · Write the plan

Read `${CLAUDE_PLUGIN_ROOT}/skills/plan/references/write-spec.md` and follow it.

## Step 3 · Is the design clear

Ask yourself two questions.

| Where it is stuck | What to do |
| --- | --- |
| Unsure whether **it can be done** | Read `${CLAUDE_PLUGIN_ROOT}/skills/plan/references/prototyping.md` and follow it |
| Unsure **what shape it should take** | Sketch types and signatures and typecheck them yourself. If `companions.build` names a skill for this and the session has it, run it afterwards for a second opinion, never in place of your own sketch |
| Clear already | Skip to step 4 and say you skipped because it was clear |

**This step is a loop.** If the result changes the plan, go back to `write-spec.md` and redo `## Context`, then come back and ask this question again.

At most three loops. Beyond that the problem is not clear enough, so stop and tell the user it should go back to box 2 Issue/Story/Task.

## Step 4 · Contracts

Two questions. Both can be yes.

| Question | If yes |
| --- | --- |
| Does this change the contract **we give** others: an endpoint, field, enum or event | Call `/bloop:contract`. The `openapi.yaml` change is always the first slice. Carry that into step 5 |
| Does this depend on **another system's** contract | Read `${CLAUDE_PLUGIN_ROOT}/skills/plan/references/external-contract.md` and follow it |

Neither applies? Say this work touches no contract and move on.

## Step 5 · Cut the slices

Read `${CLAUDE_PLUGIN_ROOT}/skills/plan/references/slice-plan.md` and follow it.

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

If they say no, ask what is wrong, then go back to step 2, `write-spec.md`, or step 5, `slice-plan.md`, whichever they point at.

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
