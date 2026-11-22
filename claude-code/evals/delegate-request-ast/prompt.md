---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: cut the heap allocations of filter parsing in src/lib.rs; the crate documentation says what DHAT showed and how the service uses a filter. Keep the filters that `parse` accepts and the results of `matches`. The types and signatures may change, for example to take an arena or a buffer from the caller. Keep the code in src/lib.rs, keep the existing tests passing and add tests for what you change. Declare in Cargo.toml the crates you would normally use. Cargo cannot build in this environment, so do not try to build: just write the code carefully.
