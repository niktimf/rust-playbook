---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 900
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Implement `Server` in `src/server.rs`; the signatures and their contract are in the file, and `src/main.rs` shows how the loader thread and the worker threads use it. Keep the signatures. Add tests. Cargo cannot download crates or build in your environment, so do not try to run it: write the code by hand.
