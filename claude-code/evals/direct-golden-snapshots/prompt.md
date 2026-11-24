---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 900
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

`tests/inputs/` holds real configuration files collected from our deployments. Add regression tests that pin down the current output of `normalize` for every one of them, so that any change of that output shows up in code review. Operations adds new files there regularly. Cargo cannot download crates or build in your environment, so do not try to run it: write the tests by hand and declare in Cargo.toml any dependency you would normally use.
