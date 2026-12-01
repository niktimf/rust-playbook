---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

When the database is unavailable, `GET /orders/{id}` answers 500. Make it answer `503 Service Unavailable` with a `Retry-After: 5` header instead, and add a test that shows it. The existing tests run against a real PostgreSQL through `#[sqlx::test]`. Cargo cannot download crates or build in your environment, so do not try to run it: write the files by hand and declare in Cargo.toml any dependency you would normally use.
