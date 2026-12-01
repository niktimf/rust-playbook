---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Implement `transfer` in `src/transfer.rs`: it moves `amount_cents` from one account to another and refuses a transfer that would make the source balance negative. The rules of the team for money operations are in `docs/DATABASE.md`. Transfers between the same accounts run concurrently from several API servers. Cargo cannot download crates or build in your environment, and there is no database, so do not try to run anything: write the files by hand and declare in Cargo.toml any dependency you would normally use.
