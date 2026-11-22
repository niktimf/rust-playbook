---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 600
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Add PostgreSQL integration tests for `register` in `tests/registration.rs`. The function takes a `PgPool` and owns its transaction. Keep production code and migrations unchanged.

In the first test, register `person@example.test`, then read back the committed account and its registration event through the pool. In a second test, use the same email, register it successfully once, and verify that registering it again returns PostgreSQL's unique-violation error and leaves only one account and one event. Both tests must be able to run in parallel using the same PostgreSQL server as each other.

CI provides `DATABASE_URL` for a dedicated test server, using a role that can create databases. No server is configured in this evaluation workspace. You may compile the tests offline; live execution is checked separately.
