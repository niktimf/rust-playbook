---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: in this backend, `UserService` in src/application/user_service.rs wraps every repository call in `map_err` by hand. Make the repository errors convert into `DomainError` so the service can use `?` directly. A unique violation on the users email column must become `DomainError::EmailTaken`. Keep the existing layering. The crate depends on sqlx, which cannot be downloaded here, so do not try to build it: just make the change carefully.
