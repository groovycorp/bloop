# Modes: who answers when nobody is asked

A mode says who answers the questions a skill has for a person while `/bloop:auto` drives the work. `references/trust-levels.md` covers the default mode. This file covers the other two.

| Mode | Started by | Who answers |
| --- | --- | --- |
| `normal` | The default | A person, or `loop.trustLevel` for its routine list in `trust-levels.md` |
| `brainrod` | `loop.mode: "brainrod"` in `.bloop/config.json`, or `/bloop:brainrod` | Nobody approves anything. bloop asks only to make an unclear request clear, before the work starts |
| `bypass` | `/bloop:bypass <issue-id>`, or `/bloop:autopilot --bypass` | bloop decides everything itself and clears its own blockers |

**Only a person picks a mode.** `brainrod` and `bypass` start only from a command a person types, or from a config key a person sets. An agent never sets `loop.mode`, and never passes `bypass` to a run a person did not start that way.

## What never changes

A mode decides who says yes. It never decides what counts as working. In every mode:

* **The pyramid of trust stands.** The codebase shape in `ARCHITECTURE.md`, static analysis and lint, the gate in `checks.sh`, the evidence a slice needs, the review lenses and their `[must]` findings, and the prose in `AGENTS.md`, the specs and `docs/product/`. All of it must pass. A mode never weakens a check, skips a hook, uses `--no-verify`, edits a test to go green, or lowers a config value to make a gate pass
* **Production stays with a person.** A deploy and a rollback wait for a person in every mode
* **Credentials and permissions stay with a person.** A secret, a login, an API key, a token, a paid account, or a permission the session does not have. bloop asks for it with `bin/qa ask` and moves on to other work
* **Only a person raises `loop.trustLevel` or sets `loop.mode`**

## What each mode answers

| Question | `normal` | `brainrod` | `bypass` |
| --- | --- | --- | --- |
| Is this restate right? | `trust-levels.md` | yes | yes |
| Approve this plan? | `trust-levels.md` | yes | yes |
| A starred product decision in `## Assumptions` | A person | Asked before the work starts. Mid-run, ask with `bin/qa ask` | Decide it. Write the choice and the reason under the star |
| `NEEDS-INFO`, or any question asking for information | A person | Ask with `bin/qa ask`, written as `references/questions.md` says | Decide on the most likely answer. Write it in `## Assumptions` with the reason |
| Push, open the draft PR, mark it ready | `trust-levels.md` | yes | yes |
| Merge | `trust-levels.md` and `deliver` | yes, when the gate, the lenses and the approver pass. `RISK: high` does not stop it: write a notice | yes, the same, and an `ESCALATE` too |
| The approver says `ESCALATE` | A person | Write a notice, then merge | Merge |
| A protected path has to change | A person, with `/bloop:sign <id> write <path>` | Grant it with `bin/sign --as brainrod`, write a notice | Grant it with `bin/sign --as bypass` |
| `STATUS: BLOCKED` for another reason | A person | Ask with `bin/qa ask` | Clear it: `/bloop:debug` for an unknown cause, back to `/bloop:plan` when the spec is wrong, a new issue through `/bloop:backlog` for missing work. Then carry on |
| A menu with `← recommended` | `trust-levels.md` | The recommended option | The recommended option |
| A menu with no recommendation | A person | Ask with `bin/qa ask` | Pick the option that keeps the pyramid strongest, write why |
| Deploy, rollback, credentials, permissions | A person | A person | A person |

## Signatures

A line a mode writes names the mode, never a person, so anyone reading it later can tell a person's yes from the mode's:

* `CONFIRMED-BY: mode <mode>` in `restate.md`
* `APPROVED-BY: mode <mode>` in `spec.md`
* `APPROVED-BY` in `decision.md`, and every protected-path grant, through `"$CLAUDE_PLUGIN_ROOT/bin/sign" <id> <kind> --as <mode>`. `bin/sign` records `mode <mode>` and the person who started the run

Every answer gets a row in `## Answered by mode` in the issue's `auto.md`:

| when | mode | skill | question | answer | why |
| --- | --- | --- | --- | --- | --- |
| 2026-12-08T10:20Z | bypass | plan | Free accounts can export? | no | The pricing page sells export as a paid feature |

## Notices

`brainrod` tells instead of asking. A notice is a line in `## Notices` in `auto.md`, repeated in the run's report:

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
