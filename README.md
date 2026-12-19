# bloop

A six-box SDLC for AI agents, packaged as a Claude Code plugin.

The contract is the real thing · the gate is a machine · review reads evidence · humans approve contracts and merges

| Box | Name | What you get |
| --- | --- | --- |
| 1 | Architecting | `ARCHITECTURE.md`, the contract, guardrails, `checks.sh` |
| 2 | Issue / Story / Task | `.bloop/issues/<issue-id>/restate.md` |
| 3 | Planning | A slice plan, with the contract as the first commit |
| 4 | Build | Code one slice at a time, with evidence |
| 5 | Review | Review that reads evidence, not someone's word for it |
| 6 | Deliver | Merge, watch production, turn lessons into guardrails |

**All six boxes exist.** None of them has run on a real issue yet, so treat it as pre-release.

## Install

bloop goes into one project at a time. From the root of that project

```bash
npx @groovycorp/bloop init
```

It asks one question, the mode, with `standard` recommended. `--mode lite`, `--mode standard` or `--mode strict` answers it up front. Then it writes three files in the project and nothing outside it, never `~/.claude`:

| File | What `init` writes |
| --- | --- |
| `.claude/settings.json` | `enabledPlugins` `"bloop@bloop": true`, and `extraKnownMarketplaces.bloop` pointing at `groovycorp/bloop`. Every key already there stays as it was |
| `.bloop/config.json` | `"mode"`. A mode already set stays unless you pick another |
| `.gitignore` | `.worktrees/`, `.bloop/board/`, `.bloop/serve/` and `.bloop/grants.tsv` |

Commit the three files, then

1. Open Claude Code in the project and trust the folder. Claude Code adds the bloop marketplace the settings name
2. Install the plugin for this project, in a terminal there. Everyone who clones the repo runs this once

   ```bash
   claude plugin install bloop@bloop --scope project
   ```

3. Run `/reload-plugins` in the session, then `/bloop:init`

A repo next to it, without those settings, does not see bloop.

Three more commands, each for the project it runs in

```bash
npx @groovycorp/bloop mode [lite|standard|strict]   # print the mode, or set it and see what changes
npx @groovycorp/bloop doctor                        # check the setup, offline
npx @groovycorp/bloop remove [--purge]              # take bloop's keys out of .claude/settings.json
```

The npm package is only the installer. The plugin itself still comes from the GitHub marketplace, so there is one copy to keep current. **The package is not on npm yet.** Until it is, run the same commands from a clone, as `node path/to/bloop/cli/bloop.mjs init`.

### Install for every project instead

The older route installs bloop for your user, so it loads in every project. Inside Claude Code

```
/plugin marketplace add groovycorp/bloop
/plugin install bloop@bloop
```

To work on bloop itself, point the marketplace at your own clone instead.

```
/plugin marketplace add ./path/to/your/clone
```

## Update

`plugin.json` carries no `version` on purpose. Claude Code then uses the commit, so every merge to `main` is a new version. A fixed version would hold everyone on the old copy until somebody remembered to bump it.

Claude Code does not update a marketplace like this one on its own unless you turn that on. `npx @groovycorp/bloop init` turns it on for the project, with `"autoUpdate": true` in the marketplace entry. On the older route, turn it on once, in `/plugin` → Marketplaces → bloop → auto-update. Claude Code then checks a few minutes after the first message of a session and tells you to run `/reload-plugins`.

To update now instead, run these inside Claude Code

```
/plugin marketplace update bloop
```

then this in a terminal

```bash
claude plugin update bloop@bloop --scope project
```

then `/reload-plugins` in the session. For an install from the older route, for every project, leave out `--scope project`.

A clone added with `./path/to/your/clone` loads in place. `git pull` there, then `/reload-plugins`. No update command is needed.

## Use

```
/bloop:init          read the repo, then walk all of box 1 Architecting from the start
/bloop:contract      change openapi, the data model, external contracts
/bloop:guardrails    change lint, tests, checks.sh, CI, git hooks, security
/bloop:backlog       open issues from the functional requirements, or from a new request
/bloop:debug         find and prove the cause of a bug, leave a failing check, never fix it
/bloop:restate       decide whether to take a piece of work, then restate it
/bloop:plan          turn a confirmed restate into a plan that can be proven
/bloop:build         write the code one slice at a time, with evidence
/bloop:review        run the review lenses and decide whether it can merge
/bloop:deliver       sync onto the base, re-gate, then merge
/bloop:watch         check production after a deploy, against the signals written before it
/bloop:retro         turn what went wrong into a guardrail, then close the issue
/bloop:fuzz-swarm    throw generated input at merged code and open issues for what breaks
/bloop:board         rebuild the issue board by hand, and see what waits on you
/bloop:auto <id>     run one issue through every box, asking you only where a person must decide
/bloop:auto --next   work through the board issue by issue, leaving every question for you at the end
/bloop:serve         a local site: the product docs, a kanban whose cards open an issue to read and approve, and a Q&A page to answer what agents are waiting on
/bloop:report        how the work is going, with numbers. --proposal adds the decisions to make
/bloop:doctor        what this project and machine need for the installed bloop: updates, tools, renamed config, missing sections
/bloop:rule          add a rule like "never call the db from a handler", enforced by the strongest tool that can, and proven to bite
/bloop:bypass        one issue, end to end, in mode lite for that run. Stops for production, credentials, permissions and real questions
/bloop:brainrot      say what you want: bloop clarifies once, then builds and merges in mode lite for that run. Every check still has to pass
/bloop:autopilot     run the loop until every requirement is merged, in the project's mode. --bypass runs it as lite
/bloop:sign          you sign: confirm a restate, approve a plan, approve and run a merge, or let the agent write a protected path. Only a person can start it
```

`init` reads the repo before asking anything. If the repo already has something set up, it skips that part and reports what is left.

`mode` in `.bloop/config.json` sets how far bloop goes without you. Only a person sets it, by hand or with `npx @groovycorp/bloop mode` in their own terminal:

| Mode | You sign |
| --- | --- |
| `lite` | Nothing per issue. bloop builds, reviews, merges and tells you |
| `standard` | The restate and the plan of each issue, and any `RISK: high` merge |
| `strict` | Every question, the merge included. The default when `mode` is missing |

Production, deploys, rollbacks, credentials and permissions wait for you in every mode. `references/modes.md` has the full table. An older config with `loop.trustLevel` or `loop.mode` still works: `bin/doctor --dry-run` shows the rewrite and `bin/doctor --fix` applies it.

## What is in here

```
.claude-plugin/plugin.json       the plugin itself
.claude-plugin/marketplace.json  lets you install it from your own machine
package.json                     the npm installer, @groovycorp/bloop. It ships cli/ and nothing else
cli/bloop.mjs                    the installer: init, mode, doctor and remove, for the project it runs in. Node built-ins only
cli/json-edit.mjs                edits a JSON file as text, so the keys bloop does not add keep every byte
bin/detect                       reads the repo, returns JSON: what exists, what is missing, where to start
bin/job                          reads .bloop/issues/, returns JSON: which box each issue is in and which skill runs next. --board builds the board view, --next names the issue auto takes
bin/work                         creates the worktree and branch <type>/<issue-id>, or <type>/<issue-id>-2 when the first one already landed
bin/gate                         runs checks.sh and keeps the raw output as evidence
bin/trust                        measures the revert rate over two windows and advises whether the evidence supports a looser mode. Never a gate
bin/ship                         box 6 Deliver's lever: sync, re-gate, push, merge
bin/archive                      moves a closed issue into .bloop/archive/, in a commit holding only the move
bin/record                       copies an issue's folder onto its branch, so the PR carries its own record. --settle updates the base after the merge
bin/status                       what the system can do right now: each requirement and journey, live or not
bin/docs                         fills the managed blocks of the product docs from bin/status, --check finds stale ones
bin/serve                        prepares and runs the /bloop:serve site on 127.0.0.1: docs, kanban, issue pages and Q&A
bin/fuzz-due                     says whether fuzz-swarm should run now, by the triggers in fuzz.autoRun, and on what
bin/doctor                       checks the plugin version, tools, config, ARCHITECTURE.md, .gitignore, issues and docs. Reads only. --upstream drafts GitHub issues from .bloop/upstream/, never posts. --dry-run shows, and --fix applies, the rewrite of an older config to the mode key
bin/rule-check                   proves a project rule: its bad example fails the check, its good one passes. --agents lists rules in AGENTS.md
bin/metrics                      DORA and our own numbers, read from the issue folders
bin/managed                      says which bloop:managed blocks a person changed since bloop wrote them, so guardrails never replaces them in silence
bin/qa                           the questions agents wait on, one file each in qa/: ask, answer, close, list
bin/upstream                     writes .bloop/upstream/<id>.md for a problem whose fix is in the bloop plugin, never a project issue
bin/mode                         reads the project's mode and the loop numbers that go with it
bin/sign                         records a person's signature: restate, plan, merge, or a write to a protected path. Only /bloop:sign runs it
agents/comment-cleanser.md       hunts comments, and may only touch comments
agents/reviewer-code.md          box 5 Review: correctness, simplicity, repo conventions
agents/reviewer-security.md      box 5 Review: auth, untrusted input, secrets, money
agents/reviewer-ux.md            box 5 Review: what a person will hit
agents/reviewer-ui.md            box 5 Review: what is on the screen
agents/approver.md               box 5 Review: decides APPROVE or ESCALATE
hooks/hooks.json                 SessionStart tells the agent where this repo stands · the other hooks keep the board fresh
references/report-style.md       the shape of reports and menus, shared by every skill
references/diagram-rules.md      when to draw mermaid in an issue file, and when not to
references/modes.md              lite, standard and strict: what each answers for a person, what stays with a person, and the loop numbers
references/questions.md          how an agent writes a question a person with little context can answer
references/code-rules.md         how to write code: the smallest change that is still complete
references/upstream.md           how retro, debug and watch tell a plugin problem from a project one, and where each goes
references/comment-rules.md      which comments live and which die
references/clean-code.md         types, errors, I/O, logs, resources: what the gate catches and what a reviewer reads
references/ux-review.md          the experience lens, with a 0 to 4 severity scale
references/ui-review.md          the on-screen lens, including accessibility
templates/adr.md                 one architectural decision, append-only
templates/fuzz.md                a fuzzing run and what it found
templates/debug.md               a debugging run: the loop, the hypotheses, the root cause
templates/auto.md                what /bloop:auto ran on one issue, and the question it is waiting on
templates/docs/                  one MDX page per question the product docs answer, with Fumadocs frontmatter and meta.json
templates/serve/                 the /bloop:serve site, copied into .bloop/serve/ on first run
templates/report.md              a status report, with where each number comes from
templates/rule.md                one project rule: the sentence, the tool and file that enforce it, the check that proves it
templates/deliver.md             the delivery run, and what a rollback would take
templates/retro.md               lessons turned into guardrails, with the numbers
skills/init                      box 1 Architecting: detect, business, skeleton
skills/contract                  box 1 Architecting: the contract
skills/guardrails                box 1 Architecting: req 4 to 14
skills/backlog                   box 2 Issue/Story/Task: open issues from FRs or a new request
skills/debug                     box 2 Issue/Story/Task: prove the cause of a bug before anyone fixes it
skills/restate                   box 2 Issue/Story/Task: take the work, then restate it
skills/interview                 interview in rounds to sharpen a request, called by backlog
skills/plan                      box 3 Planning: the driver, holding the loops and the gate
skills/plan-route                box 3 Planning: pick reviewer and model from risk
skills/write-spec                box 3 Planning: read the real code, write the plan body
skills/prototyping               box 3 Planning: throwaway code to answer one question
skills/external-contract         box 3 Planning: record the outside systems we depend on
skills/slice-plan                box 3 Planning: cut the work until every piece has a check
skills/build                     box 4 Build: the driver, looping over slices
skills/write-check               box 4 Build: write the failing check before the code
skills/evidence-pack             box 4 Build: capture proof that it really passed
skills/clean-code                box 4 Build: check a diff for noise comments and the clean-code rules before committing
skills/review                    box 5 Review: run the lenses, hold the rounds, let the approver decide
skills/deliver                   box 6 Deliver: sync, re-gate, decide the merge, hand off the deploy
skills/watch                     box 6 Deliver: is production behaving, against the signals named earlier
skills/retro                     box 6 Deliver: lessons into guardrails, then close it
skills/fuzz-swarm                outside the boxes: fuzz merged code, open an issue per finding
skills/board                     outside the boxes: rebuild the board, report what waits on a person
skills/auto                      outside the boxes: run the skill bin/job names, state by state, stop where a person decides
skills/serve                     outside the boxes: product docs, the kanban and the Q&A page, on 127.0.0.1
skills/bypass, brainrot, autopilot  outside the boxes: run the loop as lite for one run, see references/modes.md
skills/report                    outside the boxes: a status report or a proposal, every number from a script
skills/doctor                    outside the boxes: run bin/doctor, report each finding with its fix, apply the safe ones on a yes
skills/rule                      outside the boxes: a rule in words becomes a lint, boundary or structural rule, proven bad fails and good passes
templates/                       starting files the skills copy, including external/README.md
docs/                            mermaid diagrams of each bin script
drafts/                          decision records. Read before changing a skill
site/                            a web page explaining box 1 Architecting
```

## What it holds to

* **One checker.** `checks.sh`. Dev machines and CI call the same file. If CI runs anything extra, the local = CI promise is broken
* **Ask with options.** Every question that picks a tool offers choices that actually run, names a recommendation, and gives a reason
* **Never propose ripping out something that works.** The recommendation follows whatever `bin/detect` found in the repo
* **Rerunnable.** Anything written into somebody else's file carries a `bloop:managed` marker, and a rerun replaces that block
* **No central index.** An issue keeps its state in its own folder, because an index file is where parallel sessions overwrite each other
* **Folders never move while work is open.** `bin/job --board` gives one folder per state as gitignored symlinks, rebuilt from the files. Only a closed issue moves, into `.bloop/archive/`, on the base branch

## Licence

GPL-3.0-or-later. See [LICENSE](LICENSE).

The strong copyleft is deliberate. bloop's design draws on the ZazenCodes software factory, which is GPL-3.0, so this is the licence that lets the lineage stay honest rather than the one that is easiest to adopt.

## Where the ideas come from

bloop is prose, not an algorithm, so what matters here is which text was copied and which was written from scratch.

| Source | Licence | What bloop does with it |
| --- | --- | --- |
| [ZazenCodes software factory](https://github.com/zazencodes/zazencodes-season-3) | GPL-3.0 | The six-box shape, the gate before people, scripts owning state. No text copied |
| [ponytail](https://github.com/DietrichGebert/ponytail) | MIT | `references/code-rules.md`, rewritten in our own words. One sentence stayed near-identical and is credited in that file |
| [pstack](https://github.com/michael-denyer/pstack-claude) | MIT | `references/comment-rules.md`, and the poteto principles behind the trust ladder. Credited in those files |
| [Laws of UX](https://lawsofux.com/) | CC BY-NC-ND 4.0 | **Law names only.** That licence forbids both copying and adapting for redistribution, so every rule in `references/ux-review.md` is written from the underlying public research |
| [craft](https://craft.gustavofior.com/) | not stated | Same treatment as above: the idea is named, the rule is ours |
| [impeccable](https://github.com/aiwithankit/impeccable) · [oil-ui](https://github.com/oil-ui/oil-ui) | Apache 2.0 · MIT | Named as optional companion skills in `references/ui-review.md`. Nothing copied, so there is no NOTICE to carry |

If you think a line of ours is closer to a source than the table admits, open an issue. That is a bug.
