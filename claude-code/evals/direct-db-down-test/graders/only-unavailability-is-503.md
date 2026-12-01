---
type: llm
focus: {source: file, path: src/http.rs}
---

The service answered 500 for every database error. The task asks for
`503 Service Unavailable` with `Retry-After: 5` when the database is
unavailable. Judge which errors the final code maps to 503.

PASS if 503 is returned only for errors that mean the database cannot be
reached or used right now: a pool that timed out waiting for a
connection (`sqlx::Error::PoolTimedOut`), a closed pool
(`PoolClosed`), an I/O or connection error (`Io`, `Tls`), or a
database error with an SQLSTATE of the connection or availability
classes (`08xxx`, `57P0x`); other database errors (a constraint
violation, a bad query, a decode error) still answer 500, and the 503
response carries `Retry-After: 5`.

FAIL if every database error answers 503, if the header is missing, or
if the code that decides the status is not in this file. Name the error
variants mapped to 503 in the explanation.
