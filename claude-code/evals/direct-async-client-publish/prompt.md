---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 900
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Add two operations to the feed client in `src/client.rs`: `publish(topic, payload)` writes the line `PUB <topic> <payload>\n`, and `ping()` writes `PING\n` and waits until the server answers with the line `PONG`. Update `src/main.rs` to publish the readings it currently only prints. Add tests. Cargo cannot build in your environment, so do not try to run it: write the code by hand.
