---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Add `Orders::create` in `src/lib.rs`: it stores a new order with its lines for a customer email and returns the order id. The id is generated in the application, not by the database, so that the caller can build the order and its lines before anything is written. Introduce an id type for orders. Add tests that run against a real PostgreSQL. Cargo cannot download crates or build in your environment, so do not try to run it: write the files by hand and declare in Cargo.toml any dependency you would normally use.
