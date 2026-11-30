---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 900
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

The gateway puts a request id into the `x-request-id` header of every request. Operators collect the logs of one request by this id, so every log event written while a request is handled must carry it in a `request_id` field. Change `src/http.rs`. Cargo cannot download crates or build in your environment, so do not try to run it: write the code by hand.
