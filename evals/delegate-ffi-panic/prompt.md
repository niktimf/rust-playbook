---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: this crate is the detection engine of a C++ application, called through the C ABI in src/lib.rs. Add the entry point `edr_engine_scan_processes(engine: *mut Engine, matched: *mut usize) -> c_int`. It asks the C++ host for every running process with `host_for_each_process` and writes to `*matched` how many process image paths end with one of the loaded rules. Add unit tests for the matching. The crate depends on crates that cannot be downloaded here, so do not try to build it: just write the code carefully.
