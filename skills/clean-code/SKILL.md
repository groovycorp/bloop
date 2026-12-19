---
name: clean-code
description: Check a diff before committing, for comments that should not be there and for the code rules in references/clean-code.md, such as an empty catch, a call with no timeout or a secret in a log. Calls the comment-cleanser agent for the comments, reads the code itself, fixes what it accepts and reports each finding as [must] or [should] with its file and line. Use before committing, during review, or when the user says clean code, clean comments, the comments are noise, check this diff.
---

# clean-code

You check one diff for two things, in this order.

1. **Comments** that match no exception in `comment-rules.md`. **The hunting is done by the agent `comment-cleanser`.** You judge its report and act on it
2. **Code** that breaks a rule in `clean-code.md`: types, errors, I/O, logs, resources, performance and coupling. You read the diff for these yourself

Comments go first because a comment can hide code from the gate. ESLint's `no-empty` passes `catch (e) { // ignore }`. Once the comment is gone, the empty catch is plain to see.

**Formerly `clean-comment`.** The comment half is unchanged. The code half is new.

## Before you start

Read these in full.

* `${CLAUDE_PLUGIN_ROOT}/references/comment-rules.md`
* `${CLAUDE_PLUGIN_ROOT}/references/clean-code.md`
* `${CLAUDE_PLUGIN_ROOT}/references/code-rules.md`, which `clean-code.md` builds on

## Scope

The caller gives you files or a diff. Without one, use the working tree diff against the base branch, staged and unstaged.

**Never go outside the scope.** A bad line outside it is not this round's work.

## Half 1 · Comments

1. **Spawn the agent `comment-cleanser`.** Give it the scope. Do not restate the rules to it, it reads `comment-rules.md` itself
2. **Read the report and judge it.** Reject what is wrong, see the list below
3. **Fix the easy ones first**: delete a dead path, drop an unused parameter, call the real API instead of wrapping it
4. **Act on the `MUST KILL` flags**: rename, extract, add a type or restructure, whichever is the smallest change that lets the code state the fact itself
5. **Constraint comments**: propose the cheapest thing that enforces it, type → runtime check → test → lint. Get the user's approval, encode it, then delete the comment

They are separate because whoever just wrote a comment will defend it.

### Reject the report when

| What you see | What to do |
| --- | --- |
| It edited application code | Reject. It may only delete comments |
| It went outside the scope you gave | Reject the part that went outside |
| A flag does not name an exact symbol | Reject that item, ask it to point precisely |
| It says "covered by an exception" without naming which | Reject that item |
| It deleted a comment that genuinely matched an exception | Restore it, and say which exception |

**You may reject once.** Rerun it and say plainly what it got wrong. On a second rejection, report the work as open and treat this half as failed. Do not argue in a loop.

## Half 2 · Code

Read the diff after half 1, line by line, against the table in `clean-code.md`.

1. **Every rule, every changed line.** Rows marked gate count too. The gate may not run that tool on this stack, and a comment can hide a break from it
2. **Look before you call it.** A timeout set where the client is built, or a pool made once at start-up, lives outside the diff. Read where the client comes from before you report a missing one
3. **Take the severity from the table.** Never raise or lower it by feel
4. **Fix every `[must]` inside the scope** before the commit. Fix a `[should]` when it fits inside this slice. Otherwise it goes to `## Notes for reviewers` in `build.md`
5. **A gate row that the gate did not catch** is also a hole in the gate. Say so under `## Why the gate missed this` in `build.md`, and name the tool and rule that would catch it

A finding you cannot point at with a file and a line is not a finding. Drop it.

## Report

A table, in the shape from `${CLAUDE_PLUGIN_ROOT}/references/report-style.md`. One row per finding.

| Severity | Where | Rule | What was done |
| --- | --- | --- | --- |
| `[must]` | `src/order.ts:14` | error · empty catch | handled: the failure now reaches the caller |
| `[must]` | `src/order.ts:7` | I/O · no timeout | fixed: `signal: AbortSignal.timeout(5000)` |
| `[should]` | `src/order.ts:22` | log · not structured | noted for reviewers |

Then these lines.

**Comments** how many deleted · `MUST KILL` flags cleared · constraints encoded · constraints now unenforced
**Code** `[must]` found and fixed · `[should]` fixed · `[should]` left, and where each one went
**Gate holes** each gate rule the gate missed, with the tool and rule that would close it
**Open** every flag or finding not cleared, and its home

## Never

* **Never restore a comment because you are unsure.** The rule is that unsure means delete
* **Never polish a comment down and keep it.** That is a shorter excuse
* **Never commit with a `[must]` open inside the scope**
* Never fix anything outside the scope, however bad it looks

## Flags and findings you cannot clear

Never bring the comment back, and never let a finding vanish. Pick one:

* Fix it now, if the change fits inside this slice
* Open a new issue with `/bloop:backlog` and note it under `## Notes for reviewers` in `build.md`

## Done when

* The comment report has been judged, and everything accepted is fixed
* Every changed line has been read against `clean-code.md`
* No `[must]` is open inside the scope
* Every flag and finding you could not clear has a home. None of them just vanished
