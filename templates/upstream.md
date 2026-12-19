PLUGIN-FILE: skills/review/SKILL.md
FOUND-BY: retro of 2026-11-30-live-candle-intervals
SENT: no

# A reviewer lens can write a verdict word that review reads as a pass

A problem in the bloop plugin, not in this project. Nothing in this repo can fix it, so it is not an issue here. `bin/doctor --upstream` turns this file into a draft GitHub issue for `groovycorp/bloop`. It is sent only when a person says yes.

**This file can become a public issue.** Write nothing the project would not show a stranger: no secrets, no customer data, no private URLs. Name project paths only when they explain the problem.

## What was seen

What went wrong, in two or three sentences a stranger understands. Say what bloop did and what it should have done.

## Evidence

Facts, each with where it was read. Not opinions.

- `review/round-1/review-code.md` says `VERDICT: APPROVE`, and `bin/job` reported the round as `reviewing`
- The same line appears in 3 earlier issues, all read as a pass

## Where it lives in the plugin

The plugin files that cause it, with a line when you know it. `PLUGIN-FILE` above names the main one.

- `agents/reviewer-code.md` never says which verdict words are allowed
- `bin/job`, around line 143, treats any line other than `VERDICT: CHANGES` as a pass

## Suggested fix (not decided)

One or more shapes a fix could take. The plugin's maintainers decide.

- The reviewer agents state the two allowed lines
- `bin/job` reports a verdict line that is neither word as broken
