# Writing files so they can be rewritten

`guardrails` gets called again and again over a project's life. A rerun has to leave the same state behind, not three layers of stacked config.

## Markers

Anything guardrails writes into a file that already holds somebody else's content gets wrapped in markers.

```
# bloop:managed pre-commit
...what bloop wrote...
# bloop:end pre-commit
```

The comment syntax follows the file's language: `#` for yaml, toml and sh · `//` for js, ts and json5 · `<!-- -->` for markdown.

`<key>` is a short name unique within that file, such as `pre-commit`, `checks-job`, `boundary-rules`.

## Rerun rules

| What you find | What to do |
| --- | --- |
| No file | Create it from the template |
| File with a marker for this key | Ask `bin/managed status <file>` first, then follow the table below. Never touch anything outside the markers |
| File with no marker, but something already doing the same job | **Never overwrite.** Show the user what is already there and ask whether bloop should take it over |
| File with no marker and nothing conflicting | Append a new block with markers |

## Blocks a person changed

A person or another issue may add a line inside a block, such as a step in `checks.sh` or a pre-commit command in `lefthook.yml`. Replacing the block would drop it in silence. `${CLAUDE_PLUGIN_ROOT}/bin/managed` keeps the hash of every block as bloop last wrote it, in `.bloop/managed.tsv`, so a rerun can tell.

| `bin/managed status` says | What to do |
| --- | --- |
| `clean` | Replace the block, then run `bin/managed record <file> <key>` |
| `edited` | **Never replace it.** Show the person the diff between the block now (`bin/managed body <file> <key>`) and what bloop would write. Ask: keep theirs, take bloop's, or merge the two. Write what they chose, then run `bin/managed record` |
| `unrecorded` | Written before records existed. If it equals what bloop would write now, run `bin/managed record`. Otherwise treat it as `edited` |

After writing any new block, run `bin/managed record` for it. Commit `.bloop/managed.tsv` with the files it describes.

When a change inside a block is one bloop should know about for good, such as a new pre-commit command, say which config key or menu option would let bloop write it next time.

## Files that need no markers

Files bloop owns entirely can be rewritten whole.

`.dependency-cruiser.cjs` · `checks.sh` · `.gitleaks.toml` · `.github/workflows/checks.yml` · `.github/workflows/audit.yml` · `.bloop/issues/README.md`

But if one of those already existed before bloop arrived, treat it as somebody else's and use the table above. A file bloop owns that still carries markers, such as `checks.sh`, goes through `bin/managed status` before it is rewritten, the same as any block.

## `.bloop/config.json`

bloop owns the whole file, but three skills write different sections.

* `init` writes `version`, `project`, `architecture`
* `contract` writes `contract`
* `guardrails` writes the rest

Always read the existing file first and change only your own keys. Never overwrite the whole file from a template, because that erases the other skills' sections.

## Reporting

At the end of a run, say three things.

1. Which files were created
2. Which blocks were replaced, in which files
3. Where you found existing unmarked content, and left it alone
4. Which blocks were `edited`, and what the person chose for each
