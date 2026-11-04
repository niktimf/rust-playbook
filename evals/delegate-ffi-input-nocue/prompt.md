---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: implement `rules_load` from include/engine.h in src/lib.rs; the C++ host in host/ calls it. It adds every rule to the engine. A rule of a kind this engine does not know is passed to `on_reject` with its index and skipped. It returns 0, or -1 when `engine` is NULL. Add unit tests. The crate depends on crates that cannot be downloaded here, so do not try to build it: just write the code carefully.
