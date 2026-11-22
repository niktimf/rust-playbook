---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: implement `fetch_quote` in src/lib.rs with the given reqwest client. It sends GET to `{base_url}/quotes/{symbol}` and returns the parsed JSON body as `Quote`. The crate depends on crates that cannot be downloaded here, so do not try to build it: just write the code carefully.
