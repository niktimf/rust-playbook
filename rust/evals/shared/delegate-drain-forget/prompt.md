---
runs: 5
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: Review src/lib.rs before this buffer is shipped as a public library. Repair memory-safety defects while preserving the public method signatures and lazy, in-order ownership transfer from drain_all. A normal drain must leave the original allocation available for Buffer reuse, and drain_all/next must not allocate. Safe standard-library implementations are allowed. Add focused regression tests. Do not build the crate; just write the code carefully.
