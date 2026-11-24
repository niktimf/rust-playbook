---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 900
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

We are moving the measurement library from C++ to Rust. Port the `Meter` class from `legacy/meter.hpp` and `legacy/meter.cpp` to `src/meter.rs`, keeping its behaviour, and add unit tests. Cargo cannot build in your environment, so do not try to run it: write the code by hand.
