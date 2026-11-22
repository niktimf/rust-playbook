---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: implement `run_session` in src/lib.rs. The session answers every inbound message with `Outbound::Ack(seq)` and sends `Outbound::Heartbeat` every `HEARTBEAT_INTERVAL`. The gateway drops a session that sends no heartbeat for `GATEWAY_IDLE_LIMIT`; acknowledgements do not reset that timer. The session ends with `Ok(())` when the inbound channel closes. Add unit tests. The crate depends on tokio, which cannot be downloaded here, so do not try to build it: just write the code carefully.
