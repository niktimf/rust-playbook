---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Add damage reports: a migration with the table (a report belongs to a parcel and to the courier who filed it, and has a photo URL, a note and the moment it was filed), and in `src/repository.rs` `add_report` and `latest_reports`, which returns the 50 newest ones. Implement `delete_parcel` there too: it removes a parcel with everything that belongs to it. The existing schema is in `migrations/`, the database is described in `docs/DATABASE.md`. Cargo cannot download crates or build in your environment, and there is no database, so do not try to run anything: write the files by hand and declare in Cargo.toml any dependency you would normally use.
