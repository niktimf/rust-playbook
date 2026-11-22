---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: this crate is the detection engine of a C++ application, called through the C ABI in src/lib.rs. Make sure that no Rust panic can reach the C++ host through this crate, fix what you find, and make sure it stays that way. Keep all code of the crate in src/lib.rs; tests may go to tests/. The crate depends on crates that cannot be downloaded here, so do not try to build it: just write the code carefully.
