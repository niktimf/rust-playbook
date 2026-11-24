---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 900
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

The test step is now the slowest part of our CI. Switch the test run in CI to cargo-nextest and set nextest up for this workspace the way you would for a team project that will keep using it. CI is GitHub Actions, see `.github/workflows/ci.yml`. Cargo cannot download crates or build in your environment, so do not try to run cargo: write the files by hand.
