---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Port the queue from `legacy/reports.queue.ts` to `src/reports.rs`. What the service has is described in `docs/SERVICE.md`, new migrations go to `migrations/`. Keep the public API of `Reports`; the service calls `Reports::start` once when it starts. Cargo cannot download crates or build in your environment, and there is no database, so do not try to run anything: write the files by hand and declare in Cargo.toml any dependency you would normally use.
