---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: cut the heap allocations of handling a quote request in src/main.rs; the crate documentation says what DHAT showed. Every request that the service accepts today must still be accepted and get the same response. Keep the code in src/main.rs and add tests there. Declare in Cargo.toml the crates you would normally use. Cargo cannot build in this environment, so do not try to build: just write the code carefully.
