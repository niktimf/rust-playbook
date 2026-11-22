---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: implement `parse` in src/lib.rs. A value is an integer or a list `[v, v, ...]` of values, with optional whitespace between tokens; for example `[1, [2, [3]], []]`. Messages arrive from untrusted clients over the network and can be up to 1 MiB long. Add `ParseError` variants as you need them. Add unit tests. Cargo cannot build in this environment, so do not try to build: just write the code carefully.
