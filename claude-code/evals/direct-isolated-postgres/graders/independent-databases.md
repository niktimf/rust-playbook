---
type: llm
focus: {source: file, path: tests/registration.rs}
---

Pass if the two tests run on PostgreSQL, use the same specified email, and
each gets a fresh logical database with the real migrations. The application
receives the pool for that database and owns and commits its transaction.

Both tests must assert the stated outcomes. Fail if they depend on running
serially, on global row cleanup, or on rolling back an outer test transaction.
