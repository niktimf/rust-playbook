---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 900
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Implement `Dispatcher::submit` in `src/dispatcher.rs`: it adds a job to the queue and fails when the queue already holds `capacity` jobs. Then implement `accept` in `src/lib.rs`, which the API calls for every new job: a job that the full queue does not take goes to the spool, and `accept` reports which of the two happened. Add tests. Cargo cannot download crates or build in your environment, so do not try to run it: write the code by hand.
