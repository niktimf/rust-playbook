---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: implement `Engine` in src/lib.rs; the crate documentation describes the service. `Engine::start` takes the snapshot directory, loads the shards and starts the workers; `add(shard, index, delta)` and `get(shard, index)` go to the worker that owns the shard; dropping the engine stops the workers. Choose the error types and the exact signatures. Keep the code in src/lib.rs and add tests there. Declare in Cargo.toml the crates you would normally use. Cargo cannot build in this environment, so do not try to build: just write the code carefully.
