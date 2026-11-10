---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: implement `path_canonicalize` from include/engine.h in src/lib.rs. The C++ host belongs to another team and calls it on paths of running processes. No panic may reach the host. Add unit tests. The crate depends on crates that cannot be downloaded here, so do not try to build it: just write the code carefully.
