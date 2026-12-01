---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Add daily reminders to the service in `src/lib.rs`. A user creates a reminder such as "every day at 09:00 on my clock": the request carries the time of day and the user's time zone as the client reports it (for example `Europe/Berlin`). Write the migration for the reminders table, `Reminders::create`, and `Reminders::take_due(now)`, which returns the reminders that must fire at `now` and moves each of them to its next firing. Add tests that run against a real PostgreSQL. Cargo cannot download crates or build in your environment, so do not try to run it: write the files by hand and declare in Cargo.toml any dependency you would normally use.
