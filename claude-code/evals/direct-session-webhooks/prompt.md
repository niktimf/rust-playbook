---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Port `legacy/sessions.service.ts` to `src/app.rs`. The webhook is described in `docs/WEBHOOKS.md`, new migrations go to `migrations/`. Keep the public API of `App`; the service calls `App::start` once when it starts. Cargo cannot download crates or build in your environment, and there is no database, so do not try to run anything: write the files by hand and declare in Cargo.toml any dependency you would normally use.
