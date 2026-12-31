---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 900
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Add a `--format` option to the report CLI: `text`, which prints what the CLI prints today and stays the default, and `json`, one object such as `{"month": "2026-11", "total_cents": 12345, "lines": [{"category": "rent", "amount_cents": 10000}]}`. The product team will ask for CSV next quarter and probably for more formats after that, so adding a format should be easy. Keep the code of the formats in `src/report.rs`, leave `src/main.rs` as it is and add tests. Cargo cannot download crates or build in your environment, so do not try to run it: write the code by hand.
