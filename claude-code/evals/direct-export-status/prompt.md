---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Exports sometimes fail halfway, for example when the disk fills up, and the customer waits for a file that never comes: `Exports::start` in `src/service.rs` only logs the failure. Make the outcome of an export visible to the code that calls `Exports` (the HTTP layer will show it to the customer later), including a failure, and cover the failure with a test. Cargo cannot download crates or build in your environment, so do not try to run it: write the code by hand.
