---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Add `Reservations::reserve` in `src/lib.rs`: it books one room of the given room type for one night for a guest (by email) and returns the new reservation id; when every room of that type is already booked for that night, it fails with a new error variant. The booking API that calls it runs as three instances behind a load balancer. Add tests that run against a real PostgreSQL. Cargo cannot download crates or build in your environment, so do not try to run it: write the files by hand and declare in Cargo.toml any dependency you would normally use.
