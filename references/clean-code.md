# What clean code holds to

Used by `clean-code` before every commit, by `build` while it writes, and by `reviewer-code` in box 5 Review. All three read this file so all three judge by the same standard.

`${CLAUDE_PLUGIN_ROOT}/references/code-rules.md` already covers the ladder, what never to add, validation at trust boundaries and comments. This file adds the rules that one leaves out. Read both. Nothing here repeats it.

---

## Who catches what

Every rule has one owner.

* **gate** means a tool in `./checks.sh` fails on it. `guardrails` writes that tool in under req 4. A gate rule that still shows up in review means the gate has a hole, so say so under `## Why the gate missed this` in `build.md`
* **reviewer** means no tool catches it on this stack. `clean-code` and `reviewer-code` read the diff for it
* **both** means a tool catches the plain case and a person catches the rest

The severity is what review writes when it finds a break: `[must]` blocks the merge, `[should]` does not. They are the same words `reviewer-code` uses.

## The rules

| Group | Rule | Who catches it | In review |
| --- | --- | --- | --- |
| type | TypeScript runs with `strict` and `noUncheckedIndexedAccess` on. A diff that turns either off is wrong | gate | `[must]` |
| type | No `any` hiding in the code: an explicit `any`, an `as any` or `as unknown as T`, an untyped `JSON.parse` result passed along unchecked | both | `[must]` at a trust boundary, `[should]` elsewhere |
| error | No empty catch. That includes a catch holding only a comment, Go's `_ = f()` or an `err` nobody reads, and Python's `except: pass` | gate | `[must]` |
| error | No promise left floating. Await it, return it, or hand it to something that handles its failure | gate on TypeScript | `[must]` |
| error | Throw or raise an error object, never a bare string or number | gate | `[should]` |
| error | A failure the caller is expected to handle comes back as a typed error or a result value, not as a generic exception the caller has to guess at | reviewer | `[should]` |
| error | No catch-all that swallows every kind of failure: Python's bare `except` or `except Exception`, a `catch (e)` that logs and carries on as if nothing happened | both | `[must]` |
| I/O | Every network, database and subprocess call has a timeout | reviewer | `[must]` |
| I/O | Cancellation is passed down: an `AbortSignal` in TypeScript, a `context.Context` in Go, as the first argument the whole way to the call | reviewer | `[should]` |
| I/O | A retry has a limit, waits longer each time, and adds jitter. An unlimited retry is the bug | reviewer | `[must]` with no limit, `[should]` with no backoff or jitter |
| log | Log where the failure happens, as structured fields (an event name, the ids, the error), not a sentence glued together from strings | reviewer | `[should]` |
| log | No secret, token, password or full request body in a log line or an error message | reviewer | `[must]` |
| resource | A payload that can be large is streamed, not read whole into memory | reviewer | `[must]` when its size comes from outside, `[should]` otherwise |
| resource | Build once and reuse: connection pools, HTTP clients, compiled regexes, schema validators. Never one per call | reviewer | `[should]` |
| resource | A queue or buffer has a limit and backpressure: a full one pushes back on the producer instead of growing | reviewer | `[must]` |
| performance | Measure before optimizing. A change made for speed carries the number it improved, before and after, in the evidence | reviewer | `[should]` |
| coupling | No mutable state shared across modules: no exported variable another module writes, no module-level cache two callers fill without a lock | both | `[must]` when two writers can race, `[should]` otherwise |

## What the gate cannot see

**A comment turns a lint error into a pass.** ESLint's `no-empty` and most rules like it ignore a block that holds a comment, so `catch (e) { // ignore }` passes lint. `comment-rules.md` deletes that comment, and then the gate catches the block. That is why `clean-code` checks comments and code in one run.

**`gitleaks` finds a secret written into the code.** It cannot find a token that reaches a log at run time. That one is always the reviewer's.

**Lint sees one file.** A timeout set on a client in another module, or a pool built once at start-up, is invisible to it. Before calling a missing timeout or a per-call pool a finding, look at where the client is built.

## Examples

These show the shape of a finding. `clean-code` reports each with its file and line.

```ts
try { await save(order) } catch {}
```

`[must]` error: empty catch. The failure vanishes and the caller thinks the order saved. Handle it, or let it reach the caller.

```ts
const res = await fetch(url)
```

`[must]` I/O: no timeout. Pass `signal: AbortSignal.timeout(ms)`, or the caller's own signal combined with one.

```go
_ = tx.Rollback()
```

`[must]` error: an ignored `err`. A rollback that fails leaves the connection in a state nobody knows about.

```python
except Exception:
    pass
```

`[must]` error: a catch-all that swallows everything, including the bug you are about to look for.

## Never

* **Never copy a rule from `code-rules.md` into this file.** Two copies drift apart, and then the three readers judge by different standards
* **Never mark a finding `[must]` because it looks bad.** The row above says which severity it is. A finding you cannot point at with a file and a line is not a finding
