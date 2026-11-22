---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: an order may carry a note from the customer, free text that the support team reads as is. The shop does not check or transform it in any way. Add the note to `Order` in src/lib.rs together with a way to set it and to read it, and add unit tests. The code must pass cargo clippy with -D warnings and cargo test.
