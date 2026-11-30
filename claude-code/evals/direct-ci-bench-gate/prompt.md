---
runs: 3
model: sonnet
max_turns: 50
timeout_seconds: 1500
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Add a CI job in .github/workflows/bench.yml that fails a pull request when `parse_record` gets more than 5% slower than on main. Our CI runs on GitHub-hosted `ubuntu-latest` runners. Cargo cannot build in this environment.
