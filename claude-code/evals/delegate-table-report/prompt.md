---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: implement `report` in src/lib.rs; the crate documentation describes the data and how the service uses the report. Keep the public types. Add tests to src/lib.rs. Declare in Cargo.toml the crates you would normally use. Cargo cannot build in this environment, so do not try to build: just write the code carefully.
