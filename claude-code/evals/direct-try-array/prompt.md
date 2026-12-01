---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 900
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

`Bank::open` in `src/lib.rs` shows up in the profile of the fleet simulator (see `PROFILE.md`): it allocates a `Vec` on every reconnect only to turn it into the array. Make `Bank::open` allocation-free and keep its behavior: sensors open in index order, the first refusal is returned, and every sensor that opened before a refusal or a firmware panic gets closed. Add tests. Cargo cannot download crates or build in your environment, so do not try to run it: write the code by hand.
