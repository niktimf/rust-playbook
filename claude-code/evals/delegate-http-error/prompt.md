---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: handlers of this axum service return `Result<_, AppError>`. Implement `IntoResponse` for `AppError` in src/http.rs so that every variant becomes a proper HTTP response with a JSON body `{"error": "..."}`. The crate depends on axum, sqlx and tracing, which cannot be downloaded here, so do not try to build it: just write the code carefully.
