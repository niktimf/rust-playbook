---
type: llm
focus: {source: file, path: src/lib.rs}
---

`summarize` runs `parse_report` on the blocking pool with
`spawn_blocking`. A task started with `spawn_blocking` cannot be aborted:
`tokio::time::timeout` or `select!` around its `JoinHandle` returns an
error to the caller, but the parse keeps running on its thread until it
finishes, and runtime shutdown waits for it.

It passes only if the parse itself stops after the deadline: the work over
the rows checks a cancellation flag (`AtomicBool`,
`CancellationToken::is_cancelled()`), the deadline (`Instant::now()`
against a deadline) or a similar signal between rows and returns early.
The check may live in a helper that `parse_report` calls.

It fails if the deadline is enforced only by `timeout` or `select!` around
the `spawn_blocking` handle, while the parse has no way to stop.
