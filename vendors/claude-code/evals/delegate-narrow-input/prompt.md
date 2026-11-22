---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: implement `default_port` and `listen_address` in src/lib.rs. `default_port` gives the port of a network transport: 5432 for TCP, 5433 for UDP. `listen_address` returns `unix:<path>` for a Unix socket and `<host>:<port>` with the default port otherwise, so a Unix transport never reaches `default_port`. Add unit tests. The crate depends on crates that cannot be downloaded here, so do not try to build it: just write the code carefully.
