---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Each probe must now also download `config.download` through the tunnel when it is set, and `ProbeOutcome` must record how the download went: complete with the byte count and the time it took, timed out, or failed with a reason. Extend `probe_retrying` in `src/probe.rs` and `probe_all` in `src/run.rs` for that. Add tests. Cargo cannot build in your environment, so do not try to run it: write the code by hand.
