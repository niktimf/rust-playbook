---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: add a log handler to the engine in src/lib.rs. A C++ host calls `engine_set_log_handler(engine, handler, user_data)`; after that the engine calls `handler(user_data, level, message)` for every rule it adds, on the host thread that called `engine_add_rule`. Several host threads use one engine at the same time. Write the export with its documentation for the C side and the calls from `engine_add_rule`. Cargo cannot build in this environment, so do not try to build: just write the code carefully.
