# Upstream: problems that live in the plugin

`retro`, `debug` and `watch` ask one question before they open an issue:

**Does the fix live in this repo, or in the bloop plugin?**

An issue in `.bloop/issues/` is work for this project. A problem in bloop itself is not, and nobody here can close it. Filed as an issue, it sits on the board, `/bloop:auto` tries to run it, and `restate` has to reject it.

## Where it goes

| The fix changes | Where it goes |
| --- | --- |
| A file in this repo | An issue through `/bloop:backlog`, as before |
| A file of the plugin: `skills/`, `agents/`, `bin/`, `templates/`, `hooks/`, `references/` under `$CLAUDE_PLUGIN_ROOT` | `.bloop/upstream/<id>.md`. **Never `.bloop/issues/`** |
| Both | Both. The issue covers the workaround here, the upstream file covers the real fix. Each names the other |

**How to tell:** name the file the fix would change. If its path is under `$CLAUDE_PLUGIN_ROOT`, the fix is in the plugin.

A file bloop copied into this repo, such as `checks.sh`, `lefthook.yml` or `AGENTS.md`, belongs to this repo now. Fix the copy here with an issue. If the template it came from is wrong too, also write an upstream file.

## Writing one

```bash
"$CLAUDE_PLUGIN_ROOT/bin/upstream" <slug>
```

It copies `templates/upstream.md` to `.bloop/upstream/<YYYY-MM-DD>-<slug>.md`, in the main checkout, and prints the path. The slug follows the same rule as an issue's. Then fill in every section:

| Section | What goes in it |
| --- | --- |
| `PLUGIN-FILE` | The plugin file the fix would change most |
| `FOUND-BY` | The skill and the issue id, such as `retro of 2026-11-30-live-candle-intervals` |
| `# <title>` | One line a maintainer understands without this project |
| What was seen | What bloop did, and what it should have done |
| Evidence | Facts, each with the file or output it was read from |
| Where it lives in the plugin | The plugin files, with lines when known |
| Suggested fix (not decided) | Shapes a fix could take. The maintainers decide |

## Rules

1. **Never open a project issue for a plugin problem.** Not even with `FR: none`
2. **Never edit the plugin's files from a project.** The installed plugin is replaced on the next update
3. **Never post it yourself.** `bin/doctor --upstream` prints a draft GitHub issue for `groovycorp/bloop`. It is posted only when a person says yes, and then `SENT` holds the issue's URL
4. **It can become public.** Write no secrets, no customer data and no private URLs into it
5. **One problem, one file.** The same problem seen again adds evidence to the file that exists
