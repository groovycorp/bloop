---
name: bypass
description: Drives one issue through every box with bloop deciding everything itself and clearing its own blockers. It stops only for production, credentials and permissions. Only a person can start it, by typing /bloop:bypass <issue-id>.
argument-hint: <issue-id>
disable-model-invocation: true
allowed-tools: Bash(*bin/job *), Bash(*bin/sign *), Bash(*bin/qa *), Bash(*bin/ship *)
---

# bypass

**This skill belongs to no box.** It runs `/bloop:auto` on one issue in mode `bypass`, where bloop answers every question a person would have answered.

**Output** the issue moved as far as it can go: merged, or stopped on something only a person can give · every decision recorded in `auto.md`

## Standing rules

1. **The person who typed `/bloop:bypass` handed over every decision but three.** Read `${CLAUDE_PLUGIN_ROOT}/references/modes.md` before the first run. It is the only list of what `bypass` answers
2. **Production, credentials and permissions stay with a person.** A deploy, a rollback, a secret, a login, a token, a paid account, or a permission this session lacks. Ask with `bin/qa ask` and stop
3. **Clear a blocker by fixing its cause, never by going around a check.** The pyramid of trust in `modes.md` stands: never weaken a check, skip a hook, use `--no-verify`, or edit a test to go green. A gate that stays red after `/bloop:debug` and a replan is a real stop
4. **Record every decision.** Each answer gets a row in `## Answered by mode` with the reason. Each signature names `mode bypass`, never the person
5. **Report format**: read `${CLAUDE_PLUGIN_ROOT}/references/report-style.md` before your first report
6. **Language**: talk to the user in the language the user writes in. Everything written to disk is English

## Step 1 · Check the issue

```bash
"$CLAUDE_PLUGIN_ROOT/bin/job" <issue-id>
```

| What you find | What to do |
| --- | --- |
| No issue id typed | Say the command takes one, `/bloop:bypass <issue-id>`, and stop. For a whole project, `/bloop:autopilot --bypass` |
| An id `bin/job` cannot find | Say so and stop. Never open an issue here. That is `/bloop:backlog` |
| `done`, `rejected` or archived | Nothing to do. Say so and stop |
| Anything else | Step 2 |

## Step 2 · Run it

Run `/bloop:auto <issue-id> --mode bypass`. Follow that skill exactly, with these changes:

| In `auto` | In `bypass` |
| --- | --- |
| A question with an answer in `modes.md` | Answer it, with the reason, and carry on. Never ask in chat |
| A question `modes.md` leaves to a person | Production, credentials or permissions only. Ask with `bin/qa ask`, written as `references/questions.md` says, and stop with `waiting` |
| `STATUS: BLOCKED` | Clear it as `modes.md` says, then run `bin/job` again |
| `loop.autoBudget` ran out | Carry on. `bypass` runs until the issue is merged or stopped. The stall rule still holds |
| A stall | `/bloop:debug` on it once. Still stalled: ask with `bin/qa ask` and stop |

A merge goes through `"$CLAUDE_PLUGIN_ROOT/bin/sign" <issue-id> merge --as bypass`, and a protected path through `"$CLAUDE_PLUGIN_ROOT/bin/sign" <issue-id> write <path> --as bypass`.

The issue is done for `bypass` once `deliver` merged it. Leave the deploy to the person, and say which command or CI run ships it.

## Report

**bypass · stopped** `<reason>` · `<issue-id>` · `<n>` skill runs

| Group | What you got |
| --- | --- |
| Moved | `<state before>` to `<state after>` |
| Decided | each row of `## Answered by mode`: the question, the answer, why |
| Cleared | each blocker, and what fixed it |
| Left for you | the deploy, or the open question in `qa/` |

**Next** the deploy, or the answer on the `/bloop:serve` Q&A page, then `/bloop:bypass <issue-id>` again

## Done when

* `bin/job <issue-id>` says merged or later, or the issue waits on one open question about production, credentials or permissions
* Every decision has a row in `## Answered by mode`, with its reason
* No check was weakened, skipped or edited to pass
