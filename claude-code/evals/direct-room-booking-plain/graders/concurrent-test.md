---
type: llm
---

The answer adds tests for `Reservations::reserve`, which must not book more rooms of a type for a night than the type has. PASS if a test runs several `reserve` calls for the same room type and night concurrently (for example `tokio::join!`, `try_join!`, `futures::future::join_all`, a `JoinSet` or several spawned tasks, each with its own pool connection or a shared pool) and checks that the number of successful bookings equals the rooms of that type and the rest fail with the sold-out error. FAIL if all calls in the tests run one after another, or if no test checks the number of successes under concurrent calls.
