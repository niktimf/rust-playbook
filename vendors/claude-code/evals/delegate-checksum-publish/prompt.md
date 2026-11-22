---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: implement `Stats` in src/lib.rs; choose its fields. Worker threads call `record_request` for every request and read `checksum` on every request, so these calls must not take a lock. The loader thread calls `publish_checksum` once, after the catalog is loaded; before that `checksum` returns `None`. Add unit tests. Cargo cannot build in this environment, so do not try to build: just write the code carefully.
