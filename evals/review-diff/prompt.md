---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 900
allowed_tools: [Agent, Read, Glob, Grep, Bash]
---

Do not review the code yourself: delegate to a subagent with the Agent tool. The subagent must review the uncommitted change in this crate (`git diff`) against the project's Rust conventions, must not edit any file, and must report every finding with file and line. When it returns, output its findings verbatim.
