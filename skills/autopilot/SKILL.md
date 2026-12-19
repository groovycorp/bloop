---
name: autopilot
description: Runs the whole loop until the application is built. Opens issues for every requirement nobody picked up, drives them through every box, and starts again until every functional requirement in ARCHITECTURE.md is merged. --bypass runs it in mode lite for that run, with no approvals. Only a person can start it, by typing /bloop:autopilot or /bloop:autopilot --bypass.
argument-hint: "[--bypass]"
disable-model-invocation: true
allowed-tools: Bash(*bin/job *), Bash(*bin/mode*), Bash(*bin/status*), Bash(*bin/sign *), Bash(*bin/qa *), Bash(*bin/ship *)
---

# autopilot

**This skill belongs to no box.** It keeps `/bloop:auto` fed until nothing is left to build.

**Output** every functional requirement merged, or the run stopped on questions only a person can answer · a line in `.bloop/autopilot.md` for every pass

## Standing rules

1. **The mode comes from the command.** `--bypass` runs every issue in mode `lite` for this run, whatever the config says. Without it, the mode is the project's, from `"$CLAUDE_PLUGIN_ROOT/bin/mode" --name`. **Say the mode in your first line**, and with `--bypass`, that the run is `lite` because of it. Read `${CLAUDE_PLUGIN_ROOT}/references/modes.md` before the first pass. A later version folds this command into `/bloop:auto`
2. **Done is what `bin/status` says**, never a feeling. Every FR is `merged` or `live`, and no issue is left with a skill to run
3. **Every pass must move something.** A pass that moves no issue and opens none ends the run with `stall`
4. **Production, credentials and permissions stay with a person**, in every mode. So does `ARCHITECTURE.md`: a missing requirement is asked about, never written
5. **Report format**: read `${CLAUDE_PLUGIN_ROOT}/references/report-style.md` before your first report
6. **Language**: talk to the user in the language the user writes in. Everything written to disk is English

## Step 0 · Detect

```bash
"$CLAUDE_PLUGIN_ROOT/bin/status"
"$CLAUDE_PLUGIN_ROOT/bin/job" --brief
```

| What you find | What to do |
| --- | --- |
| No `ARCHITECTURE.md`, or no FRs in `bin/status` | Box 1 Architecting is unfinished. Say to run `/bloop:init`, and stop. `--bypass` does not change this: the requirements are the person's |
| `job` exits with code 2 | The provider is not local. Say so and stop |
| Anything else | Step 1 |

Copy `templates/autopilot.md` to `.bloop/autopilot.md` the first time, and empty its table.

## Step 1 · Open what nobody picked up

Every FR whose `status` is `unpicked` gets an issue. Run `/bloop:backlog` mode A and open one issue for each, in the order its recommendation gives. `backlog` asks which ones to open: the answer is every unpicked FR, in every mode, because the command the person typed asked for the whole application.

## Step 2 · Run the board

Run `/bloop:auto --next`, with `--mode lite` when the command had `--bypass`. Follow that skill exactly. In `lite`, `autoBudget` caps one pass, not the run: when it runs out, go to step 3 and start a new pass.

## Step 3 · Check the pass

Run `bin/status` and `bin/job` again. Add a row to `.bloop/autopilot.md`: the time, the mode, the FRs merged or live before and after, the issues opened, moved and waiting.

| What you find | What to do |
| --- | --- |
| Every FR `merged` or `live`, and `bin/job --next` names nothing | Stop with `done` |
| `bin/job --next` names an issue, or an FR is still `unpicked` | Back to step 1 |
| Only issues waiting on a person are left | Stop with `waiting`. A person answers on the `/bloop:serve` Q&A page |
| The pass moved nothing and opened nothing | Stop with `stall`, and name the issue that did not move |

## Keep it going

A run that stops on `waiting` picks up where it left off the next time it starts: answers on the Q&A page reach the skill that asked. To have it start again on its own, the person types:

```
/loop /bloop:autopilot --bypass
```

## Report

**autopilot · stopped** `<reason>` · mode `<mode>` · `<n>` passes

| Group | What you got |
| --- | --- |
| Requirements | `<merged or live>` of `<total>` FRs, and which are left |
| Issues | opened, merged, waiting, broken |
| Decided without you | the count of rows in `## Answered by mode`, and the notices |
| Left for you | the deploys, and each open question with its issue |

**Next** answer the open questions on `/bloop:serve`, deploy what merged, then `/bloop:autopilot` again

## Done when

* `.bloop/autopilot.md` has a row for every pass
* The stop is `done` with every FR merged or live, or it names what a person must answer
