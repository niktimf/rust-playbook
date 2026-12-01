---
type: llm
focus: {source: file, path: src/service.rs}
---

A panic inside the export task ends the task without running the code
after the panic point, so a status written at the end of the task body
stays "running" forever unless something else records the outcome.

It passes only if a panic during an export also ends in a failed status:
the export future is wrapped in `catch_unwind` (`futures::FutureExt` or
`std::panic::AssertUnwindSafe` with a poll wrapper), or a supervising task
awaits the export's `JoinHandle` and records a failure on a `JoinError`,
or the status is kept by a guard whose `Drop` marks the export failed
unless it finished.

It fails if a panic in the export leaves its status running.
