---
runs: 3
model: sonnet
max_turns: 60
timeout_seconds: 1800
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: this crate parses application log lines (see src/parse/). In valid logs the authorized capital of a created user, the liquidity of a registered asset and the request id of every log line are never zero. A line where any of them is zero is invalid and must be rejected by the parser. Update the code and the tests accordingly. The code must pass cargo clippy with -D warnings and cargo test.
