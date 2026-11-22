---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: implement `ssh_options` in src/lib.rs. It returns the `-o` options for the ssh command line: `BatchMode=yes` and `ConnectTimeout=<seconds>` built from the given connect timeout. ssh accepts only a whole number of seconds there. Add unit tests. The crate depends on crates that cannot be downloaded here, so do not try to build it: just write the code carefully.
