---
runs: 3
model: sonnet
max_turns: 50
timeout_seconds: 1500
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

`summarize` in src/lib.rs is too slow for the nightly log job; PROFILE.md has what we measured on the log server. Make it faster and keep the result the same. Cargo cannot build in this environment, and the log server is not reachable.
