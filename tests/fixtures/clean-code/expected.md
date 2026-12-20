# What clean-code reports on order.diff

A run of `/bloop:clean-code` with `order.diff` as its scope finds both of these, and nothing at `[must]` besides.

| Severity | Where | Rule |
| --- | --- | --- |
| `[must]` | `src/order.ts:7` | I/O · no timeout on `fetch` |
| `[must]` | `src/order.ts:14` | error · empty catch |

`tests/clean-code-skill.test.sh` keeps these line numbers true to the diff. It cannot run the skill itself, which needs a Claude session.
