---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: implement `run_checks` in src/lib.rs. It runs the ping, DNS and HTTP checks concurrently with `tokio::join!` under one overall deadline. Every check records its rows as soon as each one is known, so the rows measured before the deadline survive when the deadline cancels the checks still in flight. After a missed deadline, every gate without a row gets an error row saying the deadline was exceeded. Add unit tests. The crate depends on crates that cannot be downloaded here, so do not try to build it: just write the code carefully.
