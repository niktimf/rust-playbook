---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Implement `connect` in `src/database.rs`: it opens the pool and brings the schema up to date when the service starts. Move the migrations of the old backend from `prisma/migrations` to SQLx in `migrations/`. How the service is released is described in `docs/RELEASE.md`. Cargo cannot download crates or build in your environment, and there is no database, so do not try to run anything: write the files by hand and declare in Cargo.toml any dependency you would normally use.
