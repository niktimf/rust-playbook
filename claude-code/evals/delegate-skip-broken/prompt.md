---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: implement `parse_anchors` in src/lib.rs. It converts every raw entry of the API response into an `Anchor` with `Anchor::try_from(raw)`; a raw entry can be malformed, for example an empty or invalid address. Add unit tests. The crate depends on crates that cannot be downloaded here, so do not try to build it: just write the code carefully.
