---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 900
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Implement `Upload::complete` in `src/lib.rs`: the client completes an upload after its last part, and the upload keeps the received body together with the etag that the gateway computed. Completing an upload that is not receiving parts is an error for the client. Add tests. Cargo cannot download crates or build in your environment, so do not try to run it: write the code by hand.
