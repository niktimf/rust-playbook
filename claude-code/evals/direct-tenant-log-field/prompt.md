---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 900
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Operators filter the logs of this service by tenant. Once `get_report` in `src/http.rs` has found the tenant of the API key, every log event of that request must carry the tenant id in a `tenant` field: the events that the handler writes and also the response event that the trace layer writes when the request finishes. Cargo cannot download crates or build in your environment, so do not try to run it: write the code by hand.
