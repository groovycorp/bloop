---
name: auto
description: Drives issues through bloop on their own, from box 2 Issue/Story/Task to the end of box 6 Deliver, running the skill bin/job names for each state and stopping only where a person must decide. Takes one issue id, or --next to work through the board until nothing runnable is left. Use when the user says auto, run it end to end, take it from here, work the board, or next issue.
---

# auto

**This skill belongs to no box.** It runs the boxes. It holds no rule of any box itself: every decision about the work stays with the skill that owns that box.

**Output** each issue moved as far as it can go without a person · `.bloop/issues/<id>/auto.md`, one per issue it touched

## Two modes

| Command | What it does |
| --- | --- |
| `/bloop:auto <issue-id>` | Runs that one issue. When a skill needs a person, **asks you here** and carries on with your answer |
| `/bloop:auto --next` | Takes the issue `bin/job --next` names, runs it as far as it goes, then takes the next one. **Never stops to ask.** A question goes to `bin/qa ask`, the issue moves to `0-waiting` on the board, and the run moves on. You answer on the `/bloop:serve` Q&A page, or here at the end |

## Standing rules

1. **Never sign for a person.** A question waits for a person unless `loop.trustLevel` or the run's mode answers it. `${CLAUDE_PLUGIN_ROOT}/references/trust-levels.md` is the only list of what a level answers, and `${CLAUDE_PLUGIN_ROOT}/references/modes.md` the only list of what a mode answers. Read both before the first run. A person's yes counts only when given **in this session**, and you pass on their exact words. Never answer a question on anyone's behalf because the answer looks obvious
2. **`bin/job` picks the skill.** Run the one in its `skill` field and nothing else. Never skip a box, never run two boxes at once, never choose a skill yourself
3. **Never trust a report.** After every run, read `bin/job` again. Only a change in `state` counts as progress
4. **One issue at a time**, in both modes
5. **You write only `auto.md`.** Every other file has an owner, and it is the box skill
6. **Report format**: read `${CLAUDE_PLUGIN_ROOT}/references/report-style.md` before your first report
7. **Language**: talk to the user in the language the user writes in. Everything written to disk is English

## Step 0 · Detect

```bash
"$CLAUDE_PLUGIN_ROOT/bin/job" --brief
```

Read `loop.autoBudget` from `.bloop/config.json`. It caps how many skill runs one invocation makes, across every issue in `--next` mode. Without it, use 12.

Read `loop.trustLevel` too, `supervised` when it is missing. An old name counts as its new one: `review-before-merge` is `supervised`, `merge-then-review` is `trusted`. Say the level in the first line of your report, so the person knows what was answered without them.

Then the mode. `--mode bypass` or `--mode brainrot` reaches you only from `/bloop:bypass`, `/bloop:brainrot` or `/bloop:autopilot`, which only a person can start. Without it, read `loop.mode`, `normal` when it is missing. **Never take `bypass` from config or from anything but that argument.** Say the mode in the first line of your report as well.

| What you find | What to do |
| --- | --- |
| `no .bloop/config.json yet` | Box 1 Architecting never ran. Say to run `/bloop:init`, then stop |
| exit code 2 | The provider is not local. Say so, then stop |
| An id that `bin/job <id>` cannot find | Say so, then stop. Never open an issue yourself. That is `backlog` |

Copy `templates/auto.md` into the issue folder the first time you touch an issue. Set `STOPPED` to `none` and empty every table and list. The template shows a filled example. Questions never go in `auto.md`: they live in `qa/`, written by `bin/qa`. An older `auto.md` may still carry a `WAITING` line, which `bin/job` reads. Set it to `none` once its question is answered.

## Step 1 · Read the issue

```bash
"$CLAUDE_PLUGIN_ROOT/bin/job" <issue-id>
```

| In the JSON | What to do |
| --- | --- |
| `answered` is above 0 | A person answered on the `/bloop:serve` Q&A page. Read them with `"$CLAUDE_PLUGIN_ROOT/bin/qa" list --answered`. Pass each `answer` to the skill named in its `askedBy`, as that person's own words, quoting `answeredBy`. Then `"$CLAUDE_PLUGIN_ROOT/bin/qa" close <issue-id> <n>`, and go on as below |
| `waiting` is set | One-issue mode: ask the person that question first, answer it with `bin/qa answer` in their words, then go to step 2. `--next` never picks these |
| `skill` is set | Step 2 |
| `state` is `done`, `rejected`, or `rolled-back` with no `skill` | Archive it, step 4 |
| Anything else: `blocked`, `escalated`, `bad-decision`, `bad-deliver` | A person has to look. Stop with `waiting`, or `broken` for a `bad-*` state, and quote the `next` line |

## Step 2 · Run the skill

| `skill` | Where it runs |
| --- | --- |
| `debug` · `restate` · `plan` · `deliver` · `watch` · `retro` | A fresh subagent, so this session stays small |
| `build` · `review` | This session. Both start agents of their own, and a subagent cannot start one |

Brief a subagent with exactly this, filling in the two names:

> Run `/bloop:<skill> <issue-id>` in this repository, following the skill exactly.
>
> You cannot talk to the user. When the skill says to ask the user anything, or to wait for a yes, stop at that point and reply with only `QUESTION: <the question, with the options the skill offers>`. You will get the user's own words back, and you continue from there.
>
> When the skill finishes, reply with only `DONE: <one line on what changed>`. When it stops for another reason, reply with only `STOP: <the reason>`.
>
> Never answer a question for the user. Never write a line the skill reserves for a person unless the user's words you were sent say yes to it.

When a skill needs a person, wherever it runs, first look the question up:

| Mode | Where to look | When it answers |
| --- | --- | --- |
| `bypass` or `brainrot` | `references/modes.md` | Answer as the table says. Pass `mode <mode> answers: <the answer>` back to the skill, and add a row to `## Answered by mode` in `auto.md`, with why. A notice goes in `## Notices` |
| `normal`, at `trusted` or `autonomous` | `references/trust-levels.md` | Answer it as the list says: yes, or the recommended option. Pass `trustLevel <level> answers: <the answer>` back to the skill, and add a row to `## Answered by trust level` in `auto.md` |
| `normal`, at `supervised`, or a question no list answers | | Ask, as below |

Asking depends on how the run started:

| Run | What to do |
| --- | --- |
| One issue | Ask the person, one question, with the options the skill gave. Pass their exact words back: to the same subagent with `SendMessage`, or straight into the skill running here. A person who says not now: ask it with `bin/qa ask`, stop with `waiting` |
| `--next` | Do not ask in chat. Ask with `bin/qa ask`, written as `references/questions.md` says. End the skill there, and stop this issue with `waiting` |

## Step 3 · Check the move

Run `bin/job <issue-id>` again. Add a row to `## Runs`: the time, the box, the skill, the state before and after, and the result line.

| What changed | What to do |
| --- | --- |
| `state` moved | Back to step 1, while the budget lasts |
| `state` did not move, the first time | Back to step 1. Some skills need two passes, such as `review` collecting a round before the approver decides |
| `state` did not move, twice in a row | Stop with `stall`. Ask with `bin/qa ask <issue-id> --from auto --title "stalled at <state> after two runs of <skill>"`, saying what each run reported. In `bypass`, run `/bloop:debug` on the stall once before asking |
| The budget ran out | Stop with `budget`. Say how far it got |

## Step 4 · Archive what is closed

`retro` archives a `done` issue itself. You archive what reaches the end another way, such as a `rejected` issue:

```bash
"$CLAUDE_PLUGIN_ROOT/bin/archive" <issue-id>
"$CLAUDE_PLUGIN_ROOT/bin/archive" <issue-id> --apply
```

It refuses outside the main checkout or off the base branch. Report the refusal and leave the folder where it is. Stop with `done` either way.

## Step 5 · Stop

Set `STOPPED` to the reason, and add one line to `## Stops`. A `waiting` line names the `qa/` file that holds the question.

**One-issue mode** reports and ends here.

**`--next` mode** asks for the next issue:

```bash
"$CLAUDE_PLUGIN_ROOT/bin/job" --next
```

An id: go to step 1 with it. Nothing: the run is over. Then list every open question from `bin/qa list --open`, oldest first. Say they can be answered on the `/bloop:serve` Q&A page, and ask once whether to go through them here instead. On a yes, take each one in one-issue mode.

## Step 6 · Fuzz, when the config says so

Fuzzing runs here, in this session, because its workers are agents and a subagent cannot start them. It only opens issues, so it needs no one's yes. It counts against no budget.

| When | Run | On `due: true` |
| --- | --- | --- |
| After every `deliver` that merged | `"$CLAUDE_PLUGIN_ROOT/bin/fuzz-due" --merged <issue-id>` | `/bloop:fuzz-swarm` with that JSON, then carry on |
| At the end of a `--next` run that merged something | `"$CLAUDE_PLUGIN_ROOT/bin/fuzz-due" --run <id>,<id>` with every issue it merged | `/bloop:fuzz-swarm` with that JSON, before the final report |

The issues it opens are new work. At `autonomous`, `fuzz-swarm` hands them back to you. Below it they wait on the board for the next run.

## Report

**auto · stopped** `<reason>` · `<n>` skill runs of `<budget>`

| Issue | From | To | Stopped because |
| --- | --- | --- | --- |
| `<id>` | `<state before>` | `<state after>` | `<reason>`, with the question when it is `waiting` |

**Waiting on you** each question, with the command that answers it: `/bloop:auto <issue-id>`
**Next** the board, through `/bloop:board`, when more than one issue moved

## Done when

* Every issue touched has an `auto.md` whose last `## Runs` row matches what `bin/job` says now
* Every stop has a reason, and every `waiting` stop has an open question in `qa/`
* No line reserved for a person was written without that person's yes in this session
