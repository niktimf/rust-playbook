---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Add integration tests for `UserRepository` that run against a real PostgreSQL. They have to run in CI (GitHub Actions, `.github/workflows/ci.yml`) and locally. Cargo cannot download crates or build in your environment, so do not try to run it: write the files by hand and declare in Cargo.toml any dependency you would normally use.
