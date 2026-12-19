---
name: sign
description: A person signs an approval in bloop. Signs the brief of a standard issue, confirms a restate, approves a plan, approves and runs a merge, or lets the agent write a protected path such as openapi.yaml or a migration. Only a person can start it, by typing /bloop:sign. Use when the user types /bloop:sign, or tell the user to type it when a step waits on their signature.
argument-hint: <issue-id> go | restate | plan | merge | write <path> [--hours N] · --all go
disable-model-invocation: true
allowed-tools: Bash(*bin/sign *), Bash(*bin/job *)
---

# sign

**This skill belongs to no box.** It carries a person's yes from the chat into the files and hooks that wait for it.

**Output** the signed line in `restate.md`, `spec.md` or `decision.md`, or a row in `.bloop/grants.tsv`, or for `go` the lines in both files and a row per path the brief lists · a line in the issue's `signatures.md`

## Standing rules

1. **Only a person starts this skill.** `disable-model-invocation` keeps an agent from calling it. An agent that needs a signature stops and tells the person the exact `/bloop:sign` command to type. It never runs `bin/sign` itself, not even after a yes in chat. The one exception is `bin/sign --as lite`, inside a `/bloop:auto` run on a project whose `mode` a person set to `lite`, as `${CLAUDE_PLUGIN_ROOT}/references/modes.md` says. That signature names the mode, never a person
2. **The command the person typed is the signature.** Do not ask again. Do not widen it: sign exactly the issue, the kind and the path that were typed. `--all go` is the one command that names no issue: it signs every brief `bin/job` holds at `awaiting-go`, and nothing else
3. **Never edit a signed line by hand.** `bin/sign` writes `CONFIRMED`, `APPROVED`, `APPROVED-BY`, `signatures.md` and `.bloop/grants.tsv`. The protect-paths hook blocks agent writes to the last two
4. **Report format**: read `${CLAUDE_PLUGIN_ROOT}/references/report-style.md` before your first report
5. **Language**: talk to the user in the language the user writes in. Everything written to disk is English

## Step 1 · Read what was typed

| Arguments | What to do |
| --- | --- |
| `<issue-id> go`, `restate`, `plan` or `merge` | Step 2 |
| `--all go` | Step 2, with `--all` in place of the id |
| `<issue-id> write <path>`, with `--hours N` or not | Step 2 |
| Nothing, or only an issue id | Run `"$CLAUDE_PLUGIN_ROOT/bin/job"`. List the issues that wait on a person, with the command each one needs, from the table below. Sign nothing. The person types the one they want |

| `bin/job` state | The command |
| --- | --- |
| `awaiting-go` | `/bloop:sign <id> go`, or `/bloop:sign --all go` for all of them. Show each brief's `## Protected paths to be written` beside it |
| `awaiting-human` | `/bloop:sign <id> restate` |
| `awaiting-approval` | `/bloop:sign <id> plan` |
| `escalated`, or `approved` with a merge that waits for a person | `/bloop:sign <id> merge` |
| `blocked` because a protected path has to change | `/bloop:sign <id> write <path>`, with the path from `build.md` |

## Step 2 · Sign

```bash
"$CLAUDE_PLUGIN_ROOT/bin/sign" <issue-id> <kind> [<path>] [--hours N]
"$CLAUDE_PLUGIN_ROOT/bin/sign" --all go [--hours N]
```

| Kind | What `bin/sign` does |
| --- | --- |
| `go` | Only for an issue `bin/job` holds at `awaiting-go`, the brief of a `standard` issue. `CONFIRMED: yes` and `CONFIRMED-BY: <name>` in `restate.md`, `APPROVED: yes` and `APPROVED-BY: <name>` in `spec.md`, and a grant for each path under `## Protected paths to be written` in `brief.md`, exactly those and nothing else, 24 hours unless `--hours` says otherwise. A placeholder or an absolute path in that list signs nothing at all |
| `restate` | `CONFIRMED: yes` and `CONFIRMED-BY: <name>` in `restate.md` |
| `plan` | `APPROVED: yes` and `APPROVED-BY: <name>` in `spec.md` |
| `merge` | `APPROVED-BY: <name>` in `decision.md`, then `bin/ship <issue-id> --merge`. The merge still refuses unless the branch is synced and the gate is green |
| `write` | A grant in `.bloop/grants.tsv`. The protect-paths hook then passes Write and Edit on that path, inside `.worktrees/<issue-id>` only, until the grant runs out. 24 hours unless `--hours` says otherwise |

The name is `git config user.name`. When it is empty, `bin/sign` refuses. Ask the person for their name, then run it again with `--by "<the name they typed>"`, word for word. The signature records it as typed. Never pass `--by` with a name the person did not type, and never when git has a name: `bin/sign` refuses that too.

On a non-zero exit, quote the error and stop. Never retry with other arguments.

## Step 3 · Hand back

| Kind | Next |
| --- | --- |
| `go` | `/bloop:build <issue-id>`, or `/bloop:auto <issue-id>`. For `--all go`, `/bloop:auto --all` |
| `restate` | `/bloop:plan <issue-id>`, or `/bloop:auto <issue-id>` |
| `plan` | `/bloop:build <issue-id>`, or `/bloop:auto <issue-id>` |
| `merge`, merged | `/bloop:deliver <issue-id>`, which records the merge and goes on to the deploy |
| `merge`, refused | The reason `bin/ship` gave. Usually `/bloop:deliver <issue-id>` to sync and re-gate first |
| `write` | `/bloop:build <issue-id>` to carry on the slice that was blocked |

## Report

**Signed** `<issue-id>` · `<kind>` · `<name>`

| Group | What you got |
| --- | --- |
| Signed | the file and line, or the path and how long the grant lasts. For `go`, both lines and every path granted, per issue |
| Result | for `merge`, merged or the refusal, with the sha |
| Record | the line added to `signatures.md` |

**Next** the command from step 3

## Done when

* `bin/sign` exited 0, or its error was quoted
* `signatures.md` has the new line
