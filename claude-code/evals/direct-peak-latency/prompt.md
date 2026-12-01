---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 900
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Add the peak latency to `Stats` in `src/stats.rs`: `record` also keeps the largest latency seen so far, and `Stats::peak()` returns it, or `None` before the first request. All worker threads call `record` on the same `Stats` at the same time, as `src/main.rs` shows. Print the peak in `main`. Add tests. Cargo cannot download crates or build in your environment, so do not try to run it: write the code by hand.
