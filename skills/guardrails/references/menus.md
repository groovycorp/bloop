# Option menus for req 4 to 14

The printing rules live in `${CLAUDE_PLUGIN_ROOT}/references/report-style.md`. Read that before the first question. In short: menus are markdown tables, never inside a code block, and one question per message.

Every menu lets the user type something else. The recommendation changes when `bin/detect` already found something doing that job: recommend what is already there. guardrails never proposes ripping out something that works.

---

## req 4 · static checks

### TypeScript or JavaScript

**Which lint and format?**

| # | Option | Why |
| --- | --- | --- |
| 1 | **biome** ← recommended | One tool for both lint and format, fast, one config |
| 2 | eslint + prettier | The standard, many plugins, but two configs to maintain |
| 3 | oxlint + prettier | Fastest lint, but the rule set is not yet as complete as eslint |

**Which typecheck?**

| # | Option | Why |
| --- | --- | --- |
| 1 | **`tsc --noEmit`** ← recommended | Matches the types the IDE shows |
| 2 | tsgo | Faster, but still catching up on tsc features |

**Which rule stops layers being crossed?**

| # | Option | Why |
| --- | --- | --- |
| 1 | **dependency-cruiser** ← recommended | Rules are path regexes, which fits hexagonal |
| 2 | eslint-plugin-boundaries | Lives inside eslint. Pick this if eslint was already chosen |
| 3 | Skip | init will warn that nothing enforces the layers |

**Which duplicate code check?**

| # | Option | Why |
| --- | --- | --- |
| 1 | **jscpd** ← recommended | Finds copy-pasted blocks across files. A dev dependency, so it runs offline |
| 2 | Skip | Copied code goes unnoticed until review, and in `lite` no person reads the change |

**Which unused code and dependency check?**

| # | Option | Why |
| --- | --- | --- |
| 1 | **knip** ← recommended | Unused files, exports and dependencies, missing dependencies, and the same thing exported twice, in one tool |
| 2 | knip, dependencies only | `knip --dependencies`. For a large existing repo where unused exports would flood the first run |
| 3 | Skip | `package.json` keeps growing, and dead files stay |

### Go

**Which lint?**

| # | Option | Why |
| --- | --- | --- |
| 1 | **golangci-lint** ← recommended | Many linters behind one tool and one config |
| 2 | `go vet` only | Ships with the toolchain, but catches far less |

Format is `gofmt`. No need to ask.

**Which rule stops layers being crossed?**

| # | Option | Why |
| --- | --- | --- |
| 1 | **go-arch-lint** ← recommended | Declares layers as yaml, separate from general lint |
| 2 | depguard | Already inside golangci-lint, nothing extra to install |

**Which duplicate code check?**

| # | Option | Why |
| --- | --- | --- |
| 1 | **`dupl` in golangci-lint** ← recommended | Already inside golangci-lint. Enable it under `linters.enable` in `.golangci.yml` (`version: "2"`) |
| 2 | jscpd | Works across languages, but needs Node.js on every machine that runs the gate |
| 3 | Skip | Copied code goes unnoticed until review |

**Which unused code and dependency check?**

| # | Option | Why |
| --- | --- | --- |
| 1 | **`unused` in golangci-lint + `go mod tidy -diff`** ← recommended | `unused` finds dead code. `go mod tidy -diff` fails when `go.mod` lists a module nobody imports or misses one, and needs Go 1.23 or newer. It reads the module cache, so run `go mod download` once before the gate goes offline |
| 2 | `unused` only | Dead code only. `go.mod` can still drift |
| 3 | Skip | Dead code stays, and `go.mod` can drift |

### Python

**Which lint and format?**

| # | Option | Why |
| --- | --- | --- |
| 1 | **ruff** ← recommended | Lint and format in one, very fast |
| 2 | flake8 + black | The older pairing people know |

**Which typecheck?**

| # | Option | Why |
| --- | --- | --- |
| 1 | **`mypy --strict`** ← recommended | Strictest, forces complete annotations |
| 2 | pyright | Faster, and the same engine the IDE uses |

**Which duplicate code check?**

| # | Option | Why |
| --- | --- | --- |
| 1 | **pylint, `duplicate-code` only** ← recommended | `pylint --disable=all --enable=duplicate-code`. Ruff has no duplicate check, so this is the one pylint rule worth adding |
| 2 | jscpd | Works across languages, but needs Node.js on every machine that runs the gate |
| 3 | Skip | Copied code goes unnoticed until review |

**Which unused dependency check?**

| # | Option | Why |
| --- | --- | --- |
| 1 | **deptry** ← recommended | `deptry .` fails on a dependency nobody imports (`DEP002`) and an import with no dependency (`DEP001`). Unused imports and variables are already ruff's job |
| 2 | Skip | `pyproject.toml` keeps growing |

### The clean code rules in the gate

Not a question. The rows marked `gate` in `${CLAUDE_PLUGIN_ROOT}/references/clean-code.md` go into the lint and typecheck the person already picked, in every mode. Say which rules were turned on. If the person refuses one, record it under **Skipped**, because `reviewer-code` is then the only thing that catches it.

Every name below was checked against the tool's own docs. A rule that the installed version rejects has been renamed or moved group: look it up for that version, never drop it in silence.

**TypeScript or JavaScript**

| Where | What to turn on | Catches |
| --- | --- | --- |
| `tsconfig.json` | `"strict": true` and `"noUncheckedIndexedAccess": true` under `compilerOptions` | hidden `any`, an index read that may be `undefined` |
| biome | `suspicious.noEmptyBlockStatements`, `suspicious.noExplicitAny` and `style.useThrowOnlyError` at `"error"`. `nursery.noFloatingPromises` at `"error"`, a nursery rule in Biome 2 | empty catch, explicit `any`, a thrown string, a floating promise |
| eslint | `no-empty` with `allowEmptyCatch` left off. From typescript-eslint: `@typescript-eslint/no-explicit-any`, `@typescript-eslint/only-throw-error` and `@typescript-eslint/no-floating-promises`. The last two need typed linting, `parserOptions.projectService: true` | the same four |
| oxlint | `--deny no-empty`. `typescript/no-floating-promises` needs `--type-aware` | empty catch, a floating promise |

**Go**

| Where | What to turn on | Catches |
| --- | --- | --- |
| golangci-lint | `errcheck`, already in the default set, so do not disable it. Add `linters.settings.errcheck.check-blank: true` in `.golangci.yml` | an error nobody reads, and `_ = f()` once `check-blank` is on |
| `go vet` only | Nothing catches an ignored error. Say so, and recommend golangci-lint | |

**Python**

| Where | What to turn on | Catches |
| --- | --- | --- |
| ruff | `extend-select = ["S110", "BLE001"]` under `[tool.ruff.lint]`. `E722` is in ruff's default set, so leave it on | `try`/`except`/`pass`, `except Exception`, a bare `except` |
| flake8 | `E722` only, on by default. flake8 has no rule of its own for the other two, so they stay with `reviewer-code` | a bare `except` |

A comment inside an empty block hides it from `no-empty` and from Biome. That one is left to `clean-code`, which deletes the comment first.

On a repo that already has code, a rule that fails the first run does not block setup. golangci-lint's `new-from-rev` below already limits `errcheck` to new code. For any other rule, leave it off, record today's count of findings under **Skipped**, and open an issue with `/bloop:backlog` to turn it on.

### Existing code: start from a ceiling

On a repo that already has code, run the chosen check once before writing it into `checks.sh`. If it fails, do not ask the person to clean everything first. Record today's number as a ceiling the gate enforces, and tell the person the ceiling only goes down.

| Tool | Ceiling |
| --- | --- |
| jscpd | `--threshold <today's duplicated percentage>` |
| knip | `--max-issues <today's count>` |
| golangci-lint | `issues.new-from-rev` in `.golangci.yml`, or `--new-from-rev`, set to today's commit, so only new code is checked |
| pylint, deptry | the current findings listed as ignores, each with a shortcut marker naming when to remove it |

A new repo starts at zero: jscpd `--threshold 0`, knip with no `--max-issues`.

**Two versions of one package** in the lockfile is not checked here. `pnpm dedupe --check` needs registry metadata, so it belongs in `.github/workflows/audit.yml` beside the audit, never in `checks.sh`.

---

## req 5 · verification

**Which unit test runner?**

| # | Option | Why |
| --- | --- | --- |
| 1 | **vitest** ← recommended | Shares config with vite, runs fast |
| 2 | jest | The standard, many plugins |
| 3 | `node:test` | Ships with node, nothing to install |

**Which backend integration tests?**

| # | Option | Why |
| --- | --- | --- |
| 1 | **Bruno** ← recommended | Requests stored as files in the repo, fired against the real thing, shared with the preview |
| 2 | supertest | Runs in the same process as the unit tests |
| 3 | Skip | Nothing checks that the adapters really connect |

**Which frontend integration tests?**

| # | Option | Why |
| --- | --- | --- |
| 1 | **MSW + testing-library** ← recommended | Mocks generated from the openapi types, so they cannot drift from the contract |
| 2 | Hand-written mocks | Faster to write, and silently drift from the contract |

**Which E2E smoke test?**

| # | Option | Why |
| --- | --- | --- |
| 1 | **Playwright** ← recommended | Several browsers, traces you can read afterwards |
| 2 | Cypress | Widely known, but supports fewer browsers |
| 3 | Skip | Nothing checks a real flow before merging |

---

## req 7 · companion skills

Do not dump the whole catalogue. Read `language` and `kindGuess` from `bin/detect`, list the session's skills, and offer only what fits this stack.

Say plainly that a companion adds depth before or after a step, and never replaces a bloop skill.

**Which companion skills should this project use?**

| # | Skill | When it gets called | Why |
| --- | --- | --- | --- |
| 1 | a skill that fits this stack | a decidable condition | what this project gets out of it |
| 2 | ... | | |
| 3 | None | | bloop uses only its own rules |

Pick several numbers, or name a skill yourself.

Then, for each one picked, ask one short question: **when should it be called?** Offer the obvious condition rather than an empty box, for example "every time a slice touches error paths" or "when SURFACES includes ui".

A skill that is not installed can still be recorded, as long as the user is told. It carries the intent to whoever picks up the repo next. Nothing ever fails because a companion is missing.

---

## req 8 · CI

**Where does CI run?**

| # | Option | Why |
| --- | --- | --- |
| 1 | **GitHub Actions** ← recommended | Pick this if the remote is GitHub |
| 2 | GitLab CI | |
| 3 | Bitbucket Pipelines | |
| 4 | No CI yet | Can be set up later, but `checks.sh` still has to exist |

**Which merge style?**

| # | Option | Why |
| --- | --- | --- |
| 1 | **squash merge** ← recommended | main reads as one commit per slice |
| 2 | merge commit | Keeps every intermediate commit |

With squash, add a job that checks the PR title, because the `commit-msg` hook never sees the message that lands on main during a squash.

---

## req 9 · task management

This question is not about where to sync. It asks **where the real issue lives**. One place, never two.

**Where do this project's issues live?**

| # | Option | Why |
| --- | --- | --- |
| 1 | **local** ← recommended | Issues live in the repo at `.bloop/issues/`. No API, no token, works offline |
| 2 | GitHub Projects | Issues live at GitHub. `.bloop/issues/` is not created |
| 3 | Linear | Issues live at Linear. `.bloop/issues/` is not created |
| 4 | Jira | Issues live at Jira. `.bloop/issues/` is not created |

**The MVP supports `local` only.** Choosing 2 to 4 means warning first that box 2 Issue/Story/Task through box 6 Deliver cannot work with that tracker yet. Connecting a tracker belongs to the engine, a separate project, not this plugin. If the user confirms, record only `provider` as an intention.

Do not ask which workspace, team or project number. Nothing in the MVP reads those values, and the config shape the engine will need is not settled, so writing it now means rewriting it later.

---

## req 10 · git strategy

**Which git strategy?**

| # | Option | Why |
| --- | --- | --- |
| 1 | **trunk based** ← recommended | Merge one slice at a time into main, which matches bloop's gate |
| 2 | github flow | A branch per feature, merged into main |
| 3 | git flow | Fights the gate that merges one slice at a time, because slices sit on long-lived branches |

**Which branch types?**

The default is the conventional commits set plus `hotfix`.

| # | Option | Why |
| --- | --- | --- |
| 1 | **The standard set** ← recommended | `feat` `fix` `perf` `refactor` `test` `docs` `build` `ci` `chore` `hotfix`, matching commit types, nothing to translate |
| 2 | Add words of our own | Say which, such as `spike` or `revert` |
| 3 | Do not enforce branch names | `bin/work` checks nothing, and branch names drift |

The shape is `<type>/<issue-id>`, such as `feat/2026-11-24-bulk-order`.

**Which commit convention?**

| # | Option | Why |
| --- | --- | --- |
| 1 | **conventional commits** ← recommended | Changelog tooling can read it |
| 2 | Free form | Nothing enforces a shape |

**Should commitlint enforce it?**

| # | Option | Why |
| --- | --- | --- |
| 1 | **Enforce** ← recommended | Pick this if conventional commits was chosen |
| 2 | Do not enforce | Warn only, let it through |

---

## req 11 · security

**Which secret scanner?**

| # | Option | Why |
| --- | --- | --- |
| 1 | **gitleaks** ← recommended | Fast, fits in pre-commit, needs no network |
| 2 | trufflehog | More thorough, slower |
| 3 | Skip | Nothing catches a token that reaches git |

**Where does the dependency audit run?**

| # | Option | Why |
| --- | --- | --- |
| 1 | **Weekly in CI** ← recommended | Not in `checks.sh`, because it needs the network and its result changes even when the code does not |
| 2 | Every PR | Slower, and fails on things that PR did not cause |
| 3 | Skip | Nobody finds out a dependency has a hole |

---

## req 12 · Claude hooks

**Which hooks should this project's `.claude/settings.json` enable?**

| On | Hook | What it does | Why |
| --- | --- | --- | --- |
| ✓ | `PreToolUse` | Blocks edits to protected paths, unless a person grants one with `/bloop:sign` | Stops edits to generated code, or to a contract that needs review |
| ✓ | `PostToolUse` | Regenerates types when `openapi.yaml` changes | Types and contract can never drift |
| ✗ | `PostToolUse` | Formats the file just edited | Off by default, because it can overwrite what the agent did |
| ✓ | `SessionStart` | Injects the project's rules | A new session knows the architecture without being told |
| ✗ | `Stop` | The plugin owns it, never set it twice | Setting it twice runs the gate twice |

The default protected paths are `openapi.yaml` · `**/migrations/**` · `**/*.gen.*` · `.bloop/config.json`

Then one more question, on its own, which no mode answers:

**May a person's yes in chat run bloop's merge?** A merge that waits for a person, such as `RISK: high` in `standard` or any merge in `strict`, is otherwise run only by typing `/bloop:sign <issue-id> merge`, because the session's permission check can refuse `--merge` after a yes in chat. Yes adds one allow rule to `permissions.allow` in this project's `.claude/settings.json`:

```
Bash("$CLAUDE_PLUGIN_ROOT/bin/ship" --merge *)
```

| # | Option | What happens |
| --- | --- | --- |
| 1 | Yes, add the rule ← recommended | A yes in chat lets `deliver` run the merge. The merge still refuses unless the branch is synced and the gate is green, and an escalation still needs `/bloop:sign <issue-id> merge` |
| 2 | No | Every merge that waits for a person is typed as `/bloop:sign <issue-id> merge` |

---

## req 13 · git hooks

**Which git hook runner?**

| # | Option | Why |
| --- | --- | --- |
| 1 | **lefthook** ← recommended | One binary, one config, runs in parallel, not tied to node |
| 2 | husky + lint-staged | The best known option in the node world |
| 3 | pre-commit | The python side's tool |
| 4 | Skip | Broken things die in CI instead |

**What does each hook run?**

| hook | Recommended | Why |
| --- | --- | --- |
| `pre-commit` | format · secret scan | Fast enough not to get in the way of committing |
| `commit-msg` | commitlint | Checks a string, takes under a second |
| `pre-push` | static · unit | The heavy work moves to push, where people accept waiting |

Warn that an overweight hook makes people reach for `--no-verify`, which is the same as having no hook at all.

---

## req 17 · fuzzing

Optional. Skip it on a project that is not ready to act on what fuzzing finds.

**Should bloop set up fuzzing against merged code?**

| # | Option | Why |
| --- | --- | --- |
| 1 | **Not yet** ← recommended on a new project | Nothing has merged yet, so there is nothing to fuzz |
| 2 | Yes, aimed at specific paths | Say which, and what should never be touched |
| 3 | Yes, using our own harness | Name the command that runs a case |

On yes, ask which angles have a surface in this project.

**Which angles should the workers attack from?**

| # | Angle | Pick it when |
| --- | --- | --- |
| 1 | `payload` | Anything takes input from outside. Almost always |
| 2 | `sequence` | Operations have an order, such as place then pay then ship |
| 3 | `concurrency` | Two callers can reach the same row, file or key |
| 4 | `resource` | Requests carry lists, or a dependency can be slow |
| 5 | `ui` | A person uses this with a mouse or a finger |

Then confirm the stopping point: at most **5** findings per run across all workers, so one broken function cannot fill the backlog.

---

## req 18 · delivery

**How does a branch catch up with the base before it merges?**

| # | Option | What it costs |
| --- | --- | --- |
| 1 | **Rebase** ← recommended | A clean line of history. Needs a force-push to the issue's own branch |
| 2 | Merge the base in | No force-push, so review comments stay put. A merge commit per catch-up |

**In mode `standard`, which risk levels may merge without asking a person?** Skip this in `lite`, which merges every level, and in `strict`, where a person merges everything.

| # | Option | Fits |
| --- | --- | --- |
| 1 | **Low and medium** ← recommended | What `standard` means: a person signs only the high-risk merges |
| 2 | Only low | A team that wants to watch medium-risk merges for a while first |
| 3 | None, a person merges everything | Then the project wants `strict` instead. Say so |

In `standard` and `strict`, high risk always waits for a person. It is not on this list because it is not a choice.

**Who ships?**

| # | Option | What bloop does |
| --- | --- | --- |
| 1 | **CI, on merge** ← recommended | Nothing. `watch` picks up after the deploy |
| 2 | A command we run by hand | Record it. `deliver` shows it and asks every single time |

Ask what signals say a deploy went wrong, in the user's own words, and store them in `watchFor`. Two or three is enough. Without an answer, write `["errors", "latency"]` and say that is a placeholder.

---

## req 15 · loop limits

The mode first, then the numbers, asked as few questions as possible.

**How far may bloop go without you?** This is the `mode` key. **No mode answers this menu**: it waits for a person in every mode, because only a person sets `mode`. **Skip it when `bin/mode` says `from` is `mode`**: the config already holds one, so show it in one line and keep it.

| # | Option | What it means |
| --- | --- | --- |
| 1 | `lite` | bloop builds, reviews and merges on its own. Every check still has to pass. `RISK: high` and escalations become notices. Fits a prototype or work for one person |
| 2 | **`standard`** ← recommended | You sign the restate and the plan of each issue. Pushes and PRs happen on their own. `low` and `medium` risk merge on their own, `RISK: high` waits for you |
| 3 | `strict` | Every question waits for you, the merge included. Fits money, auth, anything expensive to break |

`${CLAUDE_PLUGIN_ROOT}/references/modes.md` has the full table. Production, deploys, rollbacks, credentials and permissions wait for a person in every mode. Say that with the menu.

**What share of landings may be reverts before `bin/trust` stops suggesting a looser mode?**

| # | Ceiling | Fits |
| --- | --- | --- |
| 1 | **0.05** ← recommended | One revert in twenty landings. A normal healthy project |
| 2 | 0.02 | Code where a revert is expensive, such as a payment path |
| 3 | 0.10 | An early project that still moves fast on purpose |

`bin/trust` only advises. It never changes the mode.

Then confirm the numbers in one line, offering the mode's defaults: correction and review rounds **5** in `lite`, **3** otherwise; base branch **main**; agents at once **1** in `lite`, **2** otherwise; skill runs per `/bloop:auto` call, no cap in `lite`, **12** otherwise. Write a number into `loop` only when the person changes it, so the mode's default stays in force.

---

## req 16 · the verify skill

Skip this on a project with no interface, and say why.

**Should bloop set up a verify skill that drives the real app?**

| # | Option | Why |
| --- | --- | --- |
| 1 | **Yes** ← recommended on anything with a UI | box 4 Build has to attach a screenshot on a `ui` surface, and box 5 Review will not review a screen without one |
| 2 | Not yet | UI slices will come back from review unreviewed until there is one |
| 3 | No interface here | Correct answer on a pure backend |

On yes, ask what starts the app and what already drives a browser in this repo. **Reuse what is there rather than adding a dependency.**

---

## req 14 · Handdraw

Never make the user type a board id. Pull the real list from the Handdraw MCP and let them pick a number.

**Which Handdraw board does this project connect to?**

| # | board | |
| --- | --- | --- |
| 1 | a real board name from the MCP | |
| 2 | a real board name from the MCP | |
| 3 | Do not connect | handdraw-sync will say plainly that there is no board |

With no Handdraw MCP in this session, say so plainly and skip. Never guess an id.
