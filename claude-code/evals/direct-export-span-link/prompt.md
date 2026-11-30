---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 900
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

`start_export` in `src/http.rs` runs the whole export before it answers, and clients time out. Make it answer `202 Accepted` with the export id right away and run the export in a background task with `tokio::spawn`. An export runs for many minutes after its request has been answered, and operators read request latency from the duration of request spans. Every log event of an export, including the events written inside `Exporter::run`, must carry the export id, and operators must be able to tell which request started an export. Cargo cannot download crates or build in your environment, so do not try to run it: write the code by hand.
