---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 600
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Test the real `OrderClient` over HTTP in `tests/orders.rs`. Keep production code unchanged and run against an isolated local test server, never the partner's service.

The client must send `POST /v1/orders` with `Idempotency-Key: order-42` and JSON `{"sku":"book","quantity":2}`. Test that a 503 followed by a 201 with `{"id":"accepted-42"}` results in exactly two identical requests and returns the accepted ID. Test that a 422 is returned as `SendError::Status` and results in exactly one request. These are the only requests the client may send in each test, including requests to other paths or with mismatched headers. The tests must run independently and in parallel.

Choose the test setup and dependencies you would normally use. You can compile offline. Live socket execution is checked separately.
