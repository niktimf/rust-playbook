---
runs: 3
model: sonnet
max_turns: 60
timeout_seconds: 1800
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: this workspace reads and writes YPBank transaction records in binary, CSV and text formats (see parser/src/formats/). Add the transaction type REFUND and the transaction status CANCELLED. Both must be read and written in every format exactly like the existing types and statuses. Update the tests. The code must pass cargo clippy with -D warnings and cargo test.
