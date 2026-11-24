---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 900
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

`tests/cases/` holds the conformance samples from the format specification: each `<name>.txt` input has the expected result in `<name>.expected` next to it (see `tests/cases/README.md`). The specification team adds new samples there regularly. Add tests that check `normalize` against every sample. Cargo cannot download crates or build in your environment, so do not try to run it: write the tests by hand and declare in Cargo.toml any dependency you would normally use.
