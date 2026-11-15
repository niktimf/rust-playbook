---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: implement `start_import` in src/lib.rs. It spawns a background task with `tokio::spawn` that saves every record of the request to the store, and returns the task's handle without waiting for it. Operators find all log events of one import by its job id, so every event of the import must carry the job id, including the events written inside the background task. Log with `tracing` when the import starts and when it ends, and log a failed import once together with what caused the failure. Add unit tests. The crate depends on tokio and tracing, which cannot be downloaded here, so do not try to build it: just write the code carefully.
