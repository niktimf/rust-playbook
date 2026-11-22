---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: add two exports to src/lib.rs for a C host. `engine_rule_name(engine, index, out, capacity, needed)` writes rule number `index` as a C string into the host's buffer `out` of `capacity` bytes. `engine_summary(engine)` returns a new C string such as `3 rules: a, b, c` that the host keeps as long as it needs. Write their documentation for the C side. Cargo cannot build in this environment, so do not try to build: just write the code carefully.
