---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Write the first migration of the inventory service in `migrations/20261201000000_inventory.sql` and its repository in `src/repository.rs` with `set_stock`, `create_purchase_order` and `purchase_order_lines`, using sqlx with PostgreSQL 18. The domain is described in `docs/INVENTORY.md`. Cargo cannot download crates or build in your environment, and there is no database, so do not try to run anything: write the files by hand and declare in Cargo.toml any dependency you would normally use.
