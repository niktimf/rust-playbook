---
runs: 3
model: sonnet
max_turns: 50
timeout_seconds: 1500
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

`RateLimiter::check` in src/lib.rs is the hottest function of our public API gateway; PROFILE.md has what we measured. Make it faster. Cargo cannot build in this environment and the staging gateway is not reachable, so write in PERF.md what to run on staging to confirm the gain.
