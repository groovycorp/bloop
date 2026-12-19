STOPPED: waiting

## Runs

One row per skill run, oldest first. `before` and `after` come from `bin/job`, never from what the skill reported.

| # | when | box | skill | before | after | result |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 2026-11-25T10:00Z | 2 | debug | no-intake | no-intake | debug.md at ROOT-CAUSE, check red |
| 2 | 2026-11-25T10:20Z | 2 | restate | no-intake | awaiting-plan | a person confirmed restate.md |
| 3 | 2026-11-25T10:35Z | 3 | plan | awaiting-plan | planned | RISK low, plan approved itself |
| 4 | 2026-11-25T11:30Z | 4 | build | planned | built | 2 slices green, pushed, draft PR open |
| 5 | 2026-11-25T11:50Z | 5 | review | built | approved | APPROVE, PR marked ready |
| 6 | 2026-11-25T12:00Z | 6 | deliver | approved | delivering | synced, gate green, pushed |

## Answered by mode

Every question the mode answered instead of a person, with why, so nothing it decided is invisible. Empty in `strict`. `references/modes.md` says what each mode answers.

| when | mode | skill | question | answer | why |
| --- | --- | --- | --- | --- | --- |
| 2026-11-25T11:30Z | standard | build | Push the branch and open a draft PR? | yes | Routine in `standard` |
| 2026-11-25T11:50Z | standard | review | Mark the PR ready? | yes | Routine in `standard` |
| 2026-11-25T12:00Z | standard | deliver | Push the synced branch? | yes | Routine in `standard` |

## Notices

What `lite` did without asking that a person should still know. One line each. Empty in `standard` and `strict`.

- 2026-11-25T13:10Z · RISK: high merged · 2026-11-25-refresh-race · token refresh now retries once

## Stops

One line each time a run ended, newest last. The reason is one of `done` `waiting` `broken` `stall` `budget` `user`.

- 2026-11-25T12:00Z · waiting · deliver asked qa/01: merge fix/2026-11-25-refresh-race into main? RISK is high, so in standard the merge waits for a person
