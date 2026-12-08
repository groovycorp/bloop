---
name: serve
description: Opens bloop's local site for a project. Docs show what the product does and how to use it, Board shows every issue as a kanban whose cards open the issue so a person can read it and approve it, and Q&A shows the questions agents are waiting on, with diagrams, so a person can answer them in the browser. Refreshes docs/product/ first. Use when the user says serve, open the board, show the kanban, approve in the browser, answer the questions, Q&A, docs, product docs, or preview the docs.
---

# serve

**This skill belongs to no box.** It shows a person where the work stands and lets them answer what is waiting on them.

**Output** `docs/product/` written or refreshed · the site running on `127.0.0.1` · its address

## The site

| Page | What a person sees | Read from |
| --- | --- | --- |
| Docs | What the product is, what works today, how to use and test it, how it works inside | `docs/product/`, and `openapi.yaml` for the API reference |
| Board | Every issue as a card in its column, from waiting and broken to done, with what runs next. A card opens its issue | `bin/job --all`, every few seconds |
| Issue | One issue's files, its open questions, and the signatures it waits on: confirm the scope, approve the plan, approve and merge. A person signs here, as `git config user.name`, or as a name they type when the project has none | `bin/job --dir`. A signature goes through `bin/sign`, the same as `/bloop:sign` |
| Q&A | Every question an agent asked with `bin/qa ask`, its diagrams, its options and the recommended one. A person answers here | `bin/qa list`. An answer goes through `bin/qa answer` |

An answer given on the Q&A page is that person's own words, and a signature given on an issue page is that person's own signature. The next `/bloop:auto`, `/bloop:autopilot` or `/bloop:brainrod` run carries it to the skill that asked.

## Standing rules

1. **The docs follow `${CLAUDE_PLUGIN_ROOT}/references/product-docs.md`.** Read it in full before step 1
2. **The site listens on `127.0.0.1` only.** The Q&A and issue pages write into the project, so it never runs on another interface
3. **The site is a view.** Never edit an issue file to change what the board shows. Fix the issue through its skill
4. **Never press Approve or Answer on the site yourself.** Not in a browser tool, not with curl, not in any mode. Those buttons are a person's signature and a person's words. To check the site, open the pages and read them
5. **Report format**: read `${CLAUDE_PLUGIN_ROOT}/references/report-style.md` before your first report
6. **Language**: talk to the user in the language the user writes in. Everything written to disk is English, unless `docs.language` says otherwise for the docs

## Step 1 · Docs

| What you find | What to do |
| --- | --- |
| No `ARCHITECTURE.md` | Skip the docs. Say the Docs page stays empty until `/bloop:init` runs. The board and Q&A still work |
| No `docs/product/`, or a page `product-docs.md` gives you is missing | **Write**, as `product-docs.md` says |
| Anything else | **Refresh**, as `product-docs.md` says |

## Step 2 · Start the site

```bash
"$CLAUDE_PLUGIN_ROOT/bin/serve"
```

It prepares the site in `.bloop/serve/`, gitignored, installs it on the first run, and prints one line of JSON: `site`, `docs`, `port`, `url` and `command`.

**Start it as a server, not as a blocking command.**

* When this session has a preview tool that starts servers from `.claude/launch.json`, add a `bloop-serve` entry there with `runtimeExecutable` set to `"$CLAUDE_PLUGIN_ROOT/bin/serve"` written out in full, `runtimeArgs` `["--run"]` and the `port`. Start it, and open `url`
* Otherwise run `"$CLAUDE_PLUGIN_ROOT/bin/serve" --run` in the background, and give the user the address

## Step 3 · Check it

Open the Docs, Board and Q&A pages, and one issue from the board, and confirm each renders. A docs page that fails to compile shows its error there: fix it in the page, never in the site. Say in one line that a person who edits a page and reloads sees the change.

When the project has an OpenAPI file, at `contract.openapi` in `.bloop/config.json` or `openapi.yaml`, the Docs page also renders the API reference from it. Its playground sends requests straight to the server named in the file, so it works only once that server runs and allows the call.

## Report

**serve · running** `<address>`

| Page | What is there |
| --- | --- |
| Docs | `<n>` pages, written or refreshed, `<n>` of `<n>` requirements live, `bin/docs --check` ✓ |
| Board | `<n>` issues: `<n>` waiting, `<n>` broken, `<n>` in progress, `<n>` done |
| Q&A | `<n>` open questions, oldest first, with the issue each one holds up |
| Signatures | `<n>` issues wait on a person's signature, each with its issue page address |

**Not covered** a page that could not be written and why, or a command in the docs that could not run
**Next** answer the open questions and sign what waits, then `/bloop:auto --next` or `/bloop:autopilot` to carry on

## Done when

* `bin/docs --check` exits 0, or the docs were skipped with the reason
* The site answers on its address, and the Docs, Board, Q&A and issue pages rendered
