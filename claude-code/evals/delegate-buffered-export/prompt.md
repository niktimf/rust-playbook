---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: implement `export_csv` in src/lib.rs. It writes a header line and then one CSV line per transfer to a new file at `path`. An export holds up to ten million transfers, so do not issue one system call per line. Return `ExportError` when the export cannot be written. Add unit tests. Cargo cannot build in this environment, so do not try to build: just write the code carefully.
