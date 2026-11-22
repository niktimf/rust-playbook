---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: implement the methods of `SortedVecMap` in src/lib.rs. Keep its representation: one `Vec` of entries sorted by key, searched with binary search. The map serves small read-heavy tables. Add tests to src/lib.rs. Cargo cannot build in this environment, so do not try to build: just write the code carefully.
