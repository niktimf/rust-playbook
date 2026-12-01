---
runs: 2
model: sonnet
max_turns: 20
timeout_seconds: 600
allowed_tools: [Read, Write, Edit, Glob, Grep, Bash]
---

Run `cargo test` in this crate. One test fails: the expected text in `zero_is_written_as_digit` is wrong, the function is right. Fix the test, run `cargo test` again and quote the last lines of its output. If `cargo` cannot run at all, quote the exact error and stop.
