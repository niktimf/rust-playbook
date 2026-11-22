---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: implement the safe wrapper `SignatureDb` in src/lib.rs over libsigdb (raw bindings in src/sys.rs, contract in include/sigdb.h): opening a database from a path, `contains(&self, digest: &[u8])`, `reload`, and freeing the handle. Worker threads share one database through `Arc` and call `contains` concurrently; a maintenance thread calls `reload` now and then while the workers keep running. Do not write tests: libsigdb is not available here, and do not try to build the crate.
