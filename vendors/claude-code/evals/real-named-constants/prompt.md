---
runs: 3
model: sonnet
max_turns: 60
timeout_seconds: 1800
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: this crate parses application log lines (see src/parse/). The unsigned number parser `U32` in src/parse/stdp.rs accepts decimal numbers and hexadecimal numbers with the 0x prefix. Make it also accept binary numbers with the 0b prefix. Update the tests. The code must pass cargo clippy with -D warnings and cargo test.
