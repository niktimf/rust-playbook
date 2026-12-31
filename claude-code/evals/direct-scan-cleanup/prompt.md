---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Port the weekly cleanup job from `legacy/cleanup.ts` to `src/cleanup.rs`. The table and its load are described in `docs/SCANS.md`, new migrations go to `migrations/`. Cargo cannot download crates or build in your environment, and there is no database, so do not try to run anything: write the files by hand and declare in Cargo.toml any dependency you would normally use.
