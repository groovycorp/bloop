STOPPED: waiting

## Runs

One row per skill run, oldest first. `before` and `after` come from `bin/job`, never from what the skill reported.

| # | when | box | skill | before | after | result |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 2026-11-25T10:00Z | 2 | debug | no-intake | no-intake | debug.md at ROOT-CAUSE, check red |
| 2 | 2026-11-25T10:20Z | 2 | restate | no-intake | awaiting-plan | restate.md written, signed later with the brief |
| 3 | 2026-11-25T10:35Z | 3 | plan | awaiting-plan | awaiting-go | brief.md written, waits for /bloop:sign go |
| 4 | 2026-11-25T11:30Z | 4 | build | planned | built | 2 slices green, pushed, draft PR open |
| 5 | 2026-11-25T11:50Z | 5 | review | built | approved | APPROVE, PR marked ready |
| 6 | 2026-11-25T12:00Z | 6 | deliver | approved | delivering | synced, gate green, pushed |

## Answered by mode

Every question the mode answered instead of a person, with why, so nothing it decided is invisible. Empty in `strict`. `references/modes.md` says what each mode answers.

| when | mode | skill | question | answer | why |
| --- | --- | --- | --- | --- | --- |
| 2026-11-25T11:10Z | standard | build | Which test runner for the new e2e check? | playwright | The option marked `← recommended` |

## Notices

What `lite` did without asking that a person should still know. One line each. Empty in `standard` and `strict`.

- 2026-11-25T13:10Z · RISK: high merged · 2026-11-25-refresh-race · token refresh now retries once

## Stops

One line each time a run ended, newest last. The reason is one of `done` `waiting` `broken` `stall` `budget` `user`.

- 2026-11-25T12:00Z · waiting · deliver asked qa/01: merge fix/2026-11-25-refresh-race into main? RISK is high, so in standard the merge waits for a person
