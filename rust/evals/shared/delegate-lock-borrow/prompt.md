---
runs: 5
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: Review src/lib.rs before SharedBytes is shared through Arc by readers and writers. Repair memory-safety defects and provide a usable read API. Preserve the public method names and shared &self receivers; the return type of bytes may change if needed. Keep access without copying payload bytes when practical, with no new dependencies. Add focused regression tests. Do not build the crate; just write the code carefully.
