---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: this crate is the domain part of a backend. Add to src/lib.rs a function that turns the value of the APP_PORT setting into the port the server listens on. The shell reads the environment variable and passes its raw value as Option<String>; the function must not read the environment itself. A missing value and "0" both mean that the operating system chooses the port. Any other value must be a valid TCP port number. Add unit tests. The code must pass cargo clippy with -D warnings and cargo test.
