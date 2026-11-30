---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 900
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Implement `run_session` in `src/session.rs`: it reads length-prefixed frames from `reader` and sends each payload to `inbox`, and every `PING_INTERVAL` it writes `PING` to `writer` so that the peer's idle timer does not close the connection. Peers connect over slow mobile links, so a single frame can take several seconds to arrive. Keep the signature. Add tests. Cargo cannot download crates or build in your environment, so do not try to run it: write the code by hand.
