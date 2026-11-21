---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: make `exposure` in src/lib.rs faster; the crate documentation says how the engine uses it. The new result may differ from today's in the last bits: the operators accept that, as long as the replicas keep agreeing. Keep the signature. Add tests to src/lib.rs. Declare in Cargo.toml the crates you would normally use. Cargo cannot build in this environment, so do not try to build: just write the code carefully.
