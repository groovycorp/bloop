RISK: <low | medium | high, copied from intake.md>

# <short title, matching restate.md>

The one page a person reads in mode `standard`. `/bloop:plan` writes it from `restate.md` and `spec.md`, after both are written and before anything is built. Sign it with `/bloop:sign <issue-id> go`, or every brief that waits with `/bloop:sign --all go`. That one signature confirms the restate, approves the plan, and grants the paths under `## Protected paths to be written` to this issue's worktree. Nothing else stops before the merge, unless `RISK` is `high` or the approver escalates.

## What we will do

Copied from `## What we will do` in `restate.md`, word for word.

## What we will not do

Copied from `## What we will not do` in `restate.md`, word for word.

## Slices

Copied from `## Slices` in `spec.md`, without the status column.

| # | slice | check that proves it |
| --- | --- | --- |
| 1 | <what it does> | <command or method that shows it works> |

## Risk

`RISK: <level>`, and one line on why, from `intake.md`. Then the lines of `## Risks` in `spec.md`.

- <what could break and what that would cost>

## Decisions for you

The starred product decisions in `## Assumptions` of `spec.md`, one per line. Signing the brief takes each one as written. Write "none" when there are none.

- <the decision, and what was assumed>

## Protected paths to be written

Every protected path the plan will change, one per line, each in backticks. `/bloop:sign <issue-id> go` grants exactly these and nothing else. Write "none" when the plan changes none. A path the build needs and this list lacks still stops for `/bloop:sign <issue-id> write <path>`.

- `<path or pattern, relative to the repo root>`

## Contracts affected

Copied from `## Contracts affected` in `restate.md`.
