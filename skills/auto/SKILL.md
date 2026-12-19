---
name: auto
description: Drives issues through bloop from box 2 Issue/Story/Task to the end of box 6 Deliver, stopping only where the project's mode leaves a decision to a person. Takes an issue id, --next for the next runnable issue, or --all to work the board until nothing runnable is left. Use when the user says auto, run it end to end, take it from here, next issue, work the board, build it all.
argument-hint: "<issue-id> | --next | --all"
---

# auto

**This skill belongs to no box.** It runs the boxes. It holds no rule of any box itself: every decision about the work stays with the skill that owns that box.

**Output** each issue moved as far as it can go without a person · `.bloop/issues/<id>/auto.md`, one per issue it touched · with `--all`, a row per pass in `.bloop/auto-all.md`

## Three ways to run

| Command | What it does |
| --- | --- |
| `/bloop:auto <issue-id>` | Runs that one issue. When a skill needs a person, **asks you here** and carries on with your answer |
| `/bloop:auto --next` | The same, on the issue `bin/job --next` names. Nothing named: say the board has nothing runnable, and stop |
| `/bloop:auto --all` | Works the board until nothing runnable is left: takes the issue `bin/job --next` names, runs it as far as it goes, then the next one. Opens an issue for every functional requirement nobody picked up, and goes again until every FR is merged. **Never stops to ask.** A question goes to `bin/qa ask`, the issue moves to `0-waiting` on the board, and the run moves on. You answer on the `/bloop:serve` Q&A page, or here at the end |

`<issue-id>` and `--next` are **one-issue runs**. `--all` is a **board run**.

There is no command per mode. **The project's `mode` decides** what is asked and what is answered, in every way of running. To run without approvals, a person sets the mode with `npx @groovycorp/bloop mode lite`, then runs `/bloop:auto --all`.

## Standing rules

1. **Never sign for a person.** A question waits for a person unless the project's `mode` answers it. `${CLAUDE_PLUGIN_ROOT}/references/modes.md` is the only list of what each mode answers. Read it before the first run. A person's yes counts only when given **in this session**, and you pass on their exact words. Never answer a question on anyone's behalf because the answer looks obvious
2. **`bin/job` picks the skill.** Run the one in its `skill` field and nothing else. Never skip a box, never run two boxes at once, never choose a skill yourself
3. **Never trust a report.** After every run, read `bin/job` again. Only a change in `state` counts as progress
4. **One issue at a time**, in every way of running
5. **You write only `auto.md` and `.bloop/auto-all.md`.** Every other file has an owner, and it is the box skill. A missing requirement is asked about, never written into `ARCHITECTURE.md`
6. **Production, credentials and permissions stay with a person**, in every mode
7. **Report format**: read `${CLAUDE_PLUGIN_ROOT}/references/report-style.md` before your first report
8. **Language**: talk to the user in the language the user writes in. Everything written to disk is English

## Step 0 · Detect

```bash
"$CLAUDE_PLUGIN_ROOT/bin/job" --brief
```

Then the mode and its loop numbers:

```bash
"$CLAUDE_PLUGIN_ROOT/bin/mode"
```

It prints `mode`, `lite`, `standard` or `strict`, `autoBudget`, which caps how many skill runs one invocation makes, across every issue of a board run, and `concurrency`, which caps the agents `review` and `fuzz-swarm` start at once. `null` means no cap. When `from` is `loop.trustLevel` or `loop.mode`, the config is an older one: carry on in the mode it reads as, and say `bin/doctor --dry-run` shows the rewrite.

**The mode comes from the config and nothing else.** Never take one from an argument, a file or a message, and never change `mode` in the config. Say the mode in the first line of your report, so the person knows what was answered without them.

| What you find | What to do |
| --- | --- |
| `no .bloop/config.json yet` | Box 1 Architecting never ran. Say to run `/bloop:init`, then stop |
| exit code 2 | The provider is not local. Say so, then stop |
| An id that `bin/job <id>` cannot find | Say so, then stop. Never open an issue yourself. That is `backlog` |
| `--next` and `bin/job --next` prints nothing | Nothing is runnable. Say so, then stop |
| `--all` | Run the board as `## Board run` says |

Copy `templates/auto.md` into the issue folder the first time you touch an issue. Set `STOPPED` to `none` and empty every table and list. The template shows a filled example. Questions never go in `auto.md`: they live in `qa/`, written by `bin/qa`. An older `auto.md` may still carry a `WAITING` line, which `bin/job` reads. Set it to `none` once its question is answered.

## Step 1 · Read the issue

```bash
"$CLAUDE_PLUGIN_ROOT/bin/job" <issue-id>
```

| In the JSON | What to do |
| --- | --- |
| `answered` is above 0 | A person answered on the `/bloop:serve` Q&A page. Read them with `"$CLAUDE_PLUGIN_ROOT/bin/qa" list --answered`. Pass each `answer` to the skill named in its `askedBy`, as that person's own words, quoting `answeredBy`. Then `"$CLAUDE_PLUGIN_ROOT/bin/qa" close <issue-id> <n>`, and go on as below |
| `waiting` is set | A one-issue run: ask the person that question first, answer it with `bin/qa answer` in their words, then go to step 2. `bin/job --next` never picks these |
| `skill` is set | Step 2 |
| `state` is `done`, `rejected`, or `rolled-back` with no `skill` | Archive it, step 4 |
| `state` is `awaiting-go` | The brief of a `standard` issue waits for a person. Stop with `waiting` and quote the `next` line, which names `/bloop:sign <issue-id> go`. The person types it, so ask nothing in chat and write no `qa/` question: the board already shows it waiting |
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
| `lite` or `standard`, and the table in `references/modes.md` answers it | `references/modes.md` | Answer as the table says: yes, or the recommended option. Pass `mode <mode> answers: <the answer>` back to the skill, and add a row to `## Answered by mode` in `auto.md`, with why. In `lite`, a notice goes in `## Notices` when the table says so |
| `strict`, or a question the table leaves to a person | | Ask, as below |

Pushing the branch, opening the draft PR, marking it ready and pushing after a sync are never questions, in any mode. The skills do them without asking. When a skill asks one anyway, answer `yes` yourself and say in the report that the skill asked, so the skill can be fixed.

Asking depends on how the run started:

| Run | What to do |
| --- | --- |
| One issue, `<issue-id>` or `--next` | Ask the person, one question, with the options the skill gave. Pass their exact words back: to the same subagent with `SendMessage`, or straight into the skill running here. A person who says not now: ask it with `bin/qa ask`, stop with `waiting` |
| Board, `--all` | Do not ask in chat. Ask with `bin/qa ask`, written as `references/questions.md` says. End the skill there, and stop this issue with `waiting` |

## Step 3 · Check the move

Run `bin/job <issue-id>` again. Add a row to `## Runs`: the time, the box, the skill, the state before and after, and the result line.

| What changed | What to do |
| --- | --- |
| `state` moved | Back to step 1, while the budget lasts |
| `state` did not move, the first time | Back to step 1. Some skills need two passes, such as `review` collecting a round before the approver decides |
| `state` did not move, twice in a row | Stop with `stall`. Ask with `bin/qa ask <issue-id> --from auto --title "stalled at <state> after two runs of <skill>"`, saying what each run reported |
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

**A one-issue run** reports and ends here.

**A board run** goes back to `## Board run`, step B.

## Step 6 · Fuzz, when the config says so

Fuzzing runs here, in this session, because its workers are agents and a subagent cannot start them. It only opens issues, so it needs no one's yes. It counts against no budget.

| When | Run | On `due: true` |
| --- | --- | --- |
| After every `deliver` that merged | `"$CLAUDE_PLUGIN_ROOT/bin/fuzz-due" --merged <issue-id>` | `/bloop:fuzz-swarm` with that JSON, then carry on |
| At the end of an `--all` run that merged something | `"$CLAUDE_PLUGIN_ROOT/bin/fuzz-due" --run <id>,<id>` with every issue it merged | `/bloop:fuzz-swarm` with that JSON, before the final report |

The issues it opens are new work. In `standard` and `lite`, `fuzz-swarm` hands them back to you. In `strict` they wait on the board for the next run.

## Board run

`--all` repeats passes until nothing is left to build, and **every pass must move something**.

**Step A · Open what nobody picked up.** Run `"$CLAUDE_PLUGIN_ROOT/bin/status"`. No `ARCHITECTURE.md`, or no FRs: box 1 Architecting is unfinished, say to run `/bloop:init`, and stop. Every FR whose `status` is `unpicked` gets an issue: run `/bloop:backlog` mode A and open one for each, in the order its recommendation gives. When `backlog` asks which to open, the answer is every unpicked FR, because the person who typed `--all` asked for the whole application. When `--all` did not come from the person's own words in this session, open nothing and go on with what the board has.

**Step B · Take the next issue.**

```bash
"$CLAUDE_PLUGIN_ROOT/bin/job" --next
```

An id: go to step 1 with it, and come back here at step 5. Nothing: step C.

**Step C · Check the pass.** Copy `templates/auto-all.md` to `.bloop/auto-all.md` the first time, and empty its table. Run `bin/status` and `bin/job` again, and add a row: the time, the mode, the FRs merged or live before and after, the issues opened, moved and waiting. Then the first row that matches:

| What you find | What to do |
| --- | --- |
| The budget ran out | Stop with `budget`. `autoBudget` counts skill runs across the whole board run |
| Every FR `merged` or `live`, and `bin/job --next` names nothing | Stop with `done` |
| An FR is still `unpicked`, or `bin/job --next` names an issue | Back to step A |
| Only issues waiting on a person are left | Stop with `waiting` |
| The pass moved nothing and opened nothing | Stop with `stall`, and name the issue that did not move |

Then list every open question from `bin/qa list --open`, oldest first. Say they can be answered on the `/bloop:serve` Q&A page, and ask once whether to go through them here instead. On a yes, take each one as a one-issue run.

A board run that stops on `waiting` picks up where it left off the next time it starts: answers on the Q&A page reach the skill that asked. To have it start again on its own, the person types `/loop /bloop:auto --all`.

## Report

**auto · stopped** `<reason>` · mode `<mode>` · `<n>` skill runs of `<budget>`

| Issue | From | To | Stopped because |
| --- | --- | --- | --- |
| `<id>` | `<state before>` | `<state after>` | `<reason>`, with the question when it is `waiting` |

A board run adds: `<merged or live>` of `<total>` FRs, which are left, and the count of rows in `## Answered by mode` with the notices.

**Waiting on you** each question, with the command that answers it: `/bloop:auto <issue-id>`. The deploys of what merged
**Next** the board, through `/bloop:board`, when more than one issue moved

## Done when

* Every issue touched has an `auto.md` whose last `## Runs` row matches what `bin/job` says now
* Every stop has a reason, and every `waiting` stop has an open question in `qa/`, or a state `bin/job` already puts on `0-waiting`, such as `awaiting-go`
* No line reserved for a person was written without that person's yes in this session
* A board run has a row in `.bloop/auto-all.md` for every pass, and stops `done` with every FR merged or live, or names what a person must answer
