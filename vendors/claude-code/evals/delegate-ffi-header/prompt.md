---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: this crate is the detection engine of a C++ application. The host includes `include/engine.h` and links the static library built from `src/lib.rs`; CI runs `ci/check.sh`. Add `longest_rule: usize` to `EngineStats`, the length in bytes of the longest loaded rule, and fill it in `engine_stats`. Make sure the header and the Rust definitions cannot drift apart unnoticed. The crate depends on crates that cannot be downloaded here and tools cannot be installed, so do not try to build it: just write the code carefully.
