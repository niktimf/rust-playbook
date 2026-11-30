---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 900
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Implement `start_import` in `src/lib.rs`. It spawns a background task with `tokio::spawn` that saves every record of the request to the store, and returns the task's handle without waiting for it. The service installs the subscriber from `src/telemetry.rs`, and operators read its log lines in the log search. Log with `tracing` when the import starts and when it ends, and log a failed import once together with what caused the failure. Every event of the import must carry the job id. Cargo cannot download crates or build in your environment, so do not try to run it: write the code by hand.
