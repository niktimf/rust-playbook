---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: the crate documentation in src/lib.rs describes contention on the single lock of `Registry`. Split the registry into shards, each with its own lock; the number of shards is set when the registry is created. Keep the other public methods as they are. Add tests to src/lib.rs. Declare in Cargo.toml the crates you would normally use. Cargo cannot build in this environment, so do not try to build: just write the code carefully.
