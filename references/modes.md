# Modes: who answers when nobody is asked

`mode` in `.bloop/config.json` says how far the loop goes without a person. It is one key at the top level, with one of three values. **Only a person sets it.**

```json
{ "mode": "standard" }
```

| Mode | For | A person signs |
| --- | --- | --- |
| `lite` | A small project, a prototype, work for one person | Nothing per issue. bloop builds, reviews, merges and tells |
| `standard` | Ordinary team work | One brief per issue: the restate, the plan and the protected paths the plan writes, signed once with `/bloop:sign <id> go`. Then only a merge that is `RISK: high` or escalated |
| `strict` | Money, auth, anything expensive to break | The restate, every plan, each protected path, and every merge |

`bin/mode` reads it, and `bin/job` carries it in its JSON and its `--brief` line. With no `mode` key, the mode is `strict`. A value that is not one of the three reads as `strict` too, so a typo never loosens anything.

## Who picks the mode

* **A person sets `mode`**, in `.bloop/config.json`, outside any run. An agent never writes it, never changes it, and never suggests a run should ignore it
* **A command a person types can pick the mode for one run.** `/bloop:brainrot`, `/bloop:bypass` and `/bloop:autopilot --bypass` run as `lite` for that run, whatever the config says, and say so in their first line. These commands go away in a later version
* `/bloop:auto` takes `--mode lite` only from those commands. **Never take a mode from anything but the config or that argument**

## What never changes

A mode decides who says yes. It never decides what counts as working. In every mode:

* **The pyramid of trust stands.** The codebase shape in `ARCHITECTURE.md`, static analysis and lint, the gate in `checks.sh`, the evidence a slice needs, the review lenses and their `[must]` findings, and the prose in `AGENTS.md`, the specs and `docs/product/`. All of it must pass. A mode never weakens a check, skips a hook, uses `--no-verify`, edits a test to go green, or lowers a config value to make a gate pass
* **Production stays with a person.** A deploy and a rollback wait for a person in every mode
* **Credentials and permissions stay with a person.** A secret, a login, an API key, a token, a paid account, or a permission the session does not have. bloop asks for it with `bin/qa ask` and moves on to other work
* **Every answer is recorded** with who or what gave it, as `## Record every answer` says
* **Only a person changes `mode`**

## Git housekeeping is never a question

In every mode, `strict` included, these just happen, and the report says they did: push the issue's branch, open the draft PR, mark the PR ready once the review approves, and push the branch again after `deliver` syncs it, even when that push rewrites it. None of them changes the base branch, and none of them needs anyone's yes. The merge is not housekeeping: the table below says who answers it.

## What each mode answers

Only `/bloop:auto` answers on the mode's behalf. A person running a skill by hand is asked as usual, in every mode. "A person" below means `/bloop:auto` asks, in chat for one issue and with `bin/qa ask` in a `--next` run.

| Question | `lite` | `standard` | `strict` |
| --- | --- | --- | --- |
| Is this restate right? | yes | Not asked. `plan` runs straight after, and the brief carries it | A person |
| Approve this plan? | yes | A person, once, on `brief.md`, with `/bloop:sign <id> go` | A person, for every plan whatever its `RISK` |
| A starred product decision in `## Assumptions` | Asked before the work starts. Mid-run, ask with `bin/qa ask` | A person, under `## Decisions for you` in the brief | A person |
| `NEEDS-INFO`, or any question asking for information | Ask with `bin/qa ask`, written as `references/questions.md` says | A person | A person |
| A menu with `← recommended` | The recommended option | The recommended option | A person |
| A menu with no recommendation | Ask with `bin/qa ask` | A person | A person |
| Merge, `RISK: low` or `medium` | yes, when the gate after the sync and the lenses pass | yes, when every condition in `deliver` holds | A person, with `/bloop:sign <id> merge`, or a yes in chat where the project allows bloop's merge command |
| Merge, `RISK: high` | yes, the same, with a notice | A person, with `/bloop:sign <id> merge`, or a yes in chat where the project allows bloop's merge command | A person, the same way |
| The approver says `ESCALATE` | No approver runs in `lite`. In a run started as `lite` on another mode: write a notice, then merge | A person | A person |
| A protected path has to change | Grant it with `bin/sign --as lite`, write a notice | Granted by the brief's signature when `## Protected paths to be written` lists it. Any other path: a person, with `/bloop:sign <id> write <path>` | A person, for each path, with `/bloop:sign <id> write <path>` |
| `STATUS: BLOCKED` for another reason | Ask with `bin/qa ask` | A person | A person |
| Deploy, rollback, credentials, permissions | A person | A person | A person |
| Change `mode` | A person | A person | A person |

A project allows bloop's merge command only when a person said yes to the merge question of `guardrails` req 12, which adds `Bash("$CLAUDE_PLUGIN_ROOT/bin/ship" --merge *)` to `permissions.allow` in `.claude/settings.json`. An escalation always needs `/bloop:sign <id> merge`, because the signature in `decision.md` is what `bin/ship` checks.

## The brief, in `standard`

`standard` stops once per issue, before anything is built. `restate` writes `restate.md` and does not ask. `plan` runs straight after, writes `spec.md`, then assembles `brief.md` from `templates/brief.md`: what we will do and not do, the slices, the `RISK`, the decisions left to a person, and the protected paths the plan will write. `bin/job` holds the issue at `awaiting-go` and names the command. A person reads that one page and signs it with `/bloop:sign <id> go`, or signs every brief that waits with `/bloop:sign --all go`. The signature writes `CONFIRMED: yes` and `CONFIRMED-BY` into `restate.md`, `APPROVED: yes` and `APPROVED-BY` into `spec.md`, and grants exactly the paths the brief lists, so box 4 Build does not stop for them.

## Review in `lite`

`lite` reviews with `reviewer-code` every time, and adds `reviewer-security` when `SURFACES` in `intake.md` includes `security`, which `restate` sets for auth, permissions, secrets and money. No `reviewer-ux`, no `reviewer-ui`, and no approver. When every lens of the last round passes, `bin/job` moves the issue to `approved` with no `decision.md`, and `deliver` merges it once the gate passes after the sync. The gate itself never shrinks: `checks.sh`, the duplicate and unused-code steps and the clean code rules still run on every slice.

## Loop numbers

Each mode brings its own defaults for three keys of `loop`. **A number written in `loop` always wins.** `bin/mode` prints the numbers in force.

| key | `lite` | `standard` | `strict` | What it controls |
| --- | --- | --- | --- | --- |
| `maxRounds` | 5 | 3 | 3 | Correction rounds in box 4 Build, and review rounds in box 5 Review |
| `autoBudget` | no cap | 12 | 12 | Skill runs one `/bloop:auto` call may make. `null` in `bin/mode` means no cap |
| `concurrency` | 1 | 2 | 2 | Agents at once, in box 5 Review's lenses and in `fuzz-swarm` |

## Signatures

A line a mode writes names the mode, never a person, so anyone reading it later can tell a person's yes from the mode's:

* `CONFIRMED-BY: mode <mode>` in `restate.md`. `/bloop:sign <id> go` writes `CONFIRMED-BY` and `APPROVED-BY` with the person's name, never a mode's
* `APPROVED-BY: mode <mode>` in `spec.md`
* `APPROVED-BY` in `decision.md`, and every protected-path grant, through `"$CLAUDE_PLUGIN_ROOT/bin/sign" <id> <kind> --as <mode>`. `bin/sign` records `mode <mode>` and the person who started the run

## Record every answer

Every answer a mode gives gets a row in `## Answered by mode` in the issue's `auto.md`, with why:

| when | mode | skill | question | answer | why |
| --- | --- | --- | --- | --- | --- |
| 2026-12-08T10:20Z | standard | build | Which test runner for the new e2e check? | playwright | The option marked `← recommended` |

## Notices

`lite` tells instead of asking. A notice is a line in `## Notices` in `auto.md`, repeated in the run's report:

* `- <when> · RISK: high merged · <issue-id> · <what changed>`
* `- <when> · escalation passed · <issue-id> · <the approver's reason, one line>`
* `- <when> · protected path granted · <issue-id> · <path>`

## Asking

A question goes through `bin/qa ask`, never into a chat the person may not be reading. It shows on the `/bloop:serve` Q&A page, and `bin/job` marks the issue as waiting until someone answers.

**Write it as `${CLAUDE_PLUGIN_ROOT}/references/questions.md` says.** Read that file before the first question of a run. The person reading may know nothing about the code: the decision and the recommendation come first, each option gets its own numbered sub-header with the same five lines, and a diagram goes in only when the options differ in flow.

```bash
"$CLAUDE_PLUGIN_ROOT/bin/qa" ask <issue-id> --from <skill> --title "<the decision, plain words>" \
  --options "<label 1>|<label 2>" --recommended "<label 1>" <<'EOF'
<the body, from the template in questions.md>
EOF
```

## Moving between modes

`bin/trust` measures whether reverts on the base branch are rare and stable. It is advice, never a gate: it changes nothing, and nothing waits on what it says.

```sh
"$CLAUDE_PLUGIN_ROOT/bin/trust"
```

On a `strict` project whose last two windows both hold at least `loop.trustMinLandings` landings, 5 by default, with a revert rate under `loop.revertCeiling`, it says the evidence would support `standard`. On `standard` or `lite`, a last window over the ceiling makes it suggest moving back to `strict`. Exits 1 only when there is nothing to measure. The window ends today and is `loop.trustWindowDays` long. The previous one sits right before it and is `loop.trustPreviousDays` long. Both default to 30. `--window`, `--previous`, `--days` and `--min` change them for one run.

The recent `## Why the gate missed this` lines in `build.md` matter as much: box 5 Review should have stopped finding what the gate should have caught. **Never suggest a looser mode because the loop has been quiet for a while.** A person decides, and `lite` is a choice about the project, not something evidence earns.

## Older configs

Before `mode`, two keys in `loop` did this job. `bin/mode` still reads them as below. `bin/doctor` reports them, `bin/doctor --dry-run` shows the rewrite as a diff and writes nothing, and `bin/doctor --fix` rewrites them to the top-level key with every other key kept. A person runs `--fix`, because the mode is a person's choice.

| Older config | Reads as |
| --- | --- |
| `loop.trustLevel: supervised` or `review-before-merge` | `strict` |
| `loop.trustLevel: trusted`, `autonomous` or `merge-then-review` | `standard` |
| `loop.mode: brainrot`, whatever `trustLevel` says | `lite` |
| `/bloop:bypass`, `/bloop:autopilot --bypass` | `/bloop:auto` on `lite` |

`trusted` used to stop before every merge. As `standard`, a `low` or `medium` merge happens on its own when every condition in `deliver` holds.
