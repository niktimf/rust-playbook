---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 900
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

A large upload once kept `summarize` in `src/lib.rs` busy for several minutes. Give `summarize` a deadline: it takes a `limit: Duration`, and if the summary is not ready within the limit it returns a new error `SummaryError::DeadlineExceeded`. Cargo cannot download crates or build in your environment, so do not try to run it: write the code by hand.
