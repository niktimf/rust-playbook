---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 900
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Add `Lobby::ban(&self, name: &PlayerName)` in `src/lobby.rs`: a banned player leaves every table and is removed from the registry. Add tests. Cargo cannot download crates or build in your environment, so do not try to run it: write the code by hand.
