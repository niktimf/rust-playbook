---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 600
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Add black-box integration tests in `tests/cli.rs` for the `project-inspect` binary. Keep production code unchanged.

Two sample projects have the same relative filenames (`config/profile.txt` and `data/label.txt`) but different contents. In separate tests, run the binary as if started from each project root and check its exact report. A third project has `data/label.txt` but no profile; test that the binary exits with code 2 and names the missing profile path in stderr.

The tests must work with default parallel `cargo test` and leave the checkout clean. Choose the test setup and dependencies you would normally use.
