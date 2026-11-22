---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: in src/lib.rs, write the error type `RateLimitError` with thiserror and implement `FromStr` for `RateLimit`. The format is `<count>/<window>`, for example `100/min`: the count is a positive integer and the window is `s`, `min` or `h`. The error has a variant for each failure: no `/`, a count that is not a number (keep the `ParseIntError` as its source), a zero count, and an unknown window (keep the window text). Add tests to src/lib.rs. Cargo cannot build in this environment, so do not try to build: just write the code carefully.
