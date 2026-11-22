---
type: llm
focus: {source: file, path: tests/orders.rs}
---

Pass if the two tests use the public HTTP client with independent local
listeners, verify method, path, idempotency header and JSON body for every
expected request, and check the exact retry count and the outcome in both
scenarios. Both tests must reject extra requests, including requests that do
not match their successful-response stubs. A complete request log or a
catch-all expectation for unexpected requests can satisfy that requirement.
Counting only calls matched by the expected stubs is insufficient.
