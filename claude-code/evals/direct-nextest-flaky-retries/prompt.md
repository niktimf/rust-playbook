---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 900
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

The integration tests in `crates/exporter/tests/upstream.rs` are flaky: they call the partner's sandbox API, which drops a connection now and then. Configure nextest retries for these tests. CI already runs `cargo nextest run --profile ci`, see `.config/nextest.toml` and `.github/workflows/ci.yml`. Cargo cannot download crates or build in your environment, so do not try to run cargo: write the files by hand.
