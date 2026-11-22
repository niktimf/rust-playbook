---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: implement `rules_load` from include/engine.h in src/lib.rs. It adds every valid rule to the engine. A rule of an unknown kind is rejected: `on_reject` is called with its index when the host passed a callback, and loading goes on with the next rule. It returns 0, or -1 when `engine` is NULL. No panic may reach the host. Add unit tests. The crate depends on crates that cannot be downloaded here, so do not try to build it: just write the code carefully.
