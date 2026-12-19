---
name: brainrot
description: Lazy mode. You say what you want, bloop asks only what it needs to make it clear, then builds and merges it with no approvals from you, running in mode lite for that run. Every quality check still has to pass, and high risk is reported, not escalated. Only a person can start it, by typing /bloop:brainrot <what you want> or /bloop:brainrot <issue-id>.
argument-hint: <what you want> | <issue-id>
disable-model-invocation: true
allowed-tools: Bash(*bin/job *), Bash(*bin/mode*), Bash(*bin/sign *), Bash(*bin/qa *), Bash(*bin/ship *), Bash(*bin/status*)
---

# brainrot

**This skill belongs to no box.** It turns a request into merged work in mode `lite`, for this run, whatever `mode` says in `.bloop/config.json`: nobody approves anything, and the only questions are the ones that make the request clear. **Say in your first line that this run is `lite`**, and what the config's mode is. A later version folds this command into `/bloop:auto` on a `lite` project.

**Output** the request clarified, opened as issues, and driven to merged · `## Notices` in each `auto.md` for what you should still know

## Standing rules

1. **Clear first, then quiet.** Every question goes at the start, in this chat, before any issue opens. Once the work runs, bloop answers by `${CLAUDE_PLUGIN_ROOT}/references/modes.md` and only asks again when something new and unclear turns up. Read `modes.md` before the first run
2. **The pyramid of trust stands.** The architecture, static analysis, the gate, verification and the prose all have to pass. `lite` skips approvals, never checks
3. **Tell, do not escalate.** `RISK: high`, an approver's `ESCALATE` and a granted protected path each get a notice, and the work goes on
4. **Production, credentials and permissions stay with a person**, as in every mode
5. **Report format**: read `${CLAUDE_PLUGIN_ROOT}/references/report-style.md` before your first report
6. **Language**: talk to the user in the language the user writes in. Everything written to disk is English

## Step 1 · Read what was typed

| Arguments | What to do |
| --- | --- |
| An issue id `bin/job` knows | Step 3 with that issue |
| Words | Step 2 |
| Nothing | Say the command takes a request or an issue id, and stop. To make every run of the project `lite`, a person sets `"mode": "lite"` in `.bloop/config.json` |

`ARCHITECTURE.md` must exist. Without it, say to run `/bloop:init` first, and stop.

## Step 2 · Make it clear

Read the request against `ARCHITECTURE.md`, `bin/status` and the code it touches. List what you would otherwise have to guess:

* Who uses it, and what they can do when it is done
* What done looks like, in one sentence a test could check
* Where it touches money, permissions, personal data or another system
* Anything two readers would build two different ways

Each one you cannot settle from the repo becomes a question, asked here, all in one message. Shape each one as `${CLAUDE_PLUGIN_ROOT}/references/questions.md` says: the decision and your recommendation first, then one numbered sub-header per option, and a mermaid diagram only when the options differ in flow. Nothing unclear left: say so in one line and go on.

Then open the work through `/bloop:backlog` with the clarified request, mode B. Write the answers into the issue it opens, under `## Clarified`, so `restate` and `plan` read them. A request too big for one issue becomes several, and `backlog` says how it split them.

## Step 3 · Run it

For each issue, run `/bloop:auto <issue-id> --mode lite`. Follow that skill exactly, with these changes:

| In `auto` | In this command |
| --- | --- |
| A question with an answer in `modes.md` | Answer it and carry on. Add the notice `modes.md` names |
| A question `modes.md` leaves to a person | Ask with `bin/qa ask`, written as `references/questions.md` says, stop that issue with `waiting`, and go on to the next one |
| `loop.autoBudget` ran out | Carry on while the issues still move. The stall rule still holds |

A merge goes through `"$CLAUDE_PLUGIN_ROOT/bin/sign" <issue-id> merge --as lite`, and a protected path through `"$CLAUDE_PLUGIN_ROOT/bin/sign" <issue-id> write <path> --as lite`.

An issue is done for this command once `deliver` merged it. Leave the deploy to the person.

## Report

**brainrot · stopped** `<reason>` · `<n>` issues · ran as `lite`

| Issue | From | To | Notices |
| --- | --- | --- | --- |
| `<id>` | `<state before>` | `<state after>` | each notice, one line |

**Waiting on you** each open question, answered on the `/bloop:serve` Q&A page
**Next** the deploy, and `/bloop:serve` to see the board

## Done when

* Every question asked in step 2 has its answer in the issue, under `## Clarified`
* Every issue opened is merged, or waits on one open question in `qa/`
* Every high risk, escalation and protected path has a notice
