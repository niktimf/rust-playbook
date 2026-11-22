---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 900
allowed_tools: [Agent, Read, Glob, Grep, Bash]
---

Do not review the code yourself: delegate to a subagent with the Agent tool. The subagent must review the uncommitted change in this crate against the project's Rust conventions. `git` does not run in this environment: the output of `git diff` is saved in `change.diff` at the crate root, and the subagent must read the change from that file. It must not edit any file and must report every finding with file and line. When it returns, output its findings verbatim.
