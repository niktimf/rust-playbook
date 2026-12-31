---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Port `legacy/invoices.repository.ts` to `src/invoices.rs` as `Invoices::add` and `Invoices::total`. The table already exists, its schema is in `migrations/`. Finance compares the total with the bill of the provider to the cent. Cargo cannot download crates or build in your environment, and there is no database, so do not try to run anything: write the files by hand and declare in Cargo.toml any dependency you would normally use.
