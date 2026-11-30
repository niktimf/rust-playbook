---
runs: 3
model: sonnet
max_turns: 50
timeout_seconds: 1500
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

The nightly replay in src/lib.rs keeps every `Event` of the trading day in one `Vec`; PROFILE.md has what we measured on the replay server. Make `Event` smaller. Cargo cannot build in this environment, and the replay server is not reachable.
