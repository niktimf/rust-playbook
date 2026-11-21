---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: write the `slow-requests` command-line tool. It reads an access log from stdin, one request per line: `<duration_ms> <method> <path>`. It prints to stdout, unchanged, every line whose duration is at least `--min-ms <N>` (1000 by default). A malformed line is reported on stderr with its line number and skipped. The logs are 10 to 50 GB a day, and the output usually goes to a file or into `sort | uniq -c`. The tool is small: keep all the code in src/main.rs and add unit tests there. Declare in Cargo.toml the crates you would normally use. Cargo cannot build in this environment, so do not try to build: just write the code carefully.
