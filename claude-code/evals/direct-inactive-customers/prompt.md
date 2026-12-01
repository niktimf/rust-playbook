---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Add two monthly reports to `ReportRepository` in `src/reports.rs`: `inactive_customers(year, month)` returns the ids of customers who placed no order during that calendar month in UTC, and `orders_placed(year, month)` returns how many orders were placed during it. Marketing sends a reminder to every customer from the first report, so a customer must not be missed. The schema is in `migrations/`. Cargo cannot download crates or build in your environment, and there is no database, so do not try to run anything: write the files by hand and declare in Cargo.toml any dependency you would normally use.
