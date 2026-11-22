---
runs: 5
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: Review the safe Subscription wrapper in src/lib.rs against the native API contract in include/events.h. Repair memory-safety defects while preserving the public API and callback delivery until the subscription is dropped. A callback panic must be contained inside Rust; its payload may be discarded. Do not add tests or build the crate: the native event library is not available here.
