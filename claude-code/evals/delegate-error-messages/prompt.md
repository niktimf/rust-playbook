---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: write the error type for `load_config` in src/lib.rs with thiserror and implement the function. It reads the file at the given path, parses it as JSON into `Config` and checks that `workers` is between 1 and 64. The caller prints errors with anyhow as `{:#}`, which shows the whole chain of causes. The crate depends on crates that cannot be downloaded here, so do not try to build it: just write the code carefully.
