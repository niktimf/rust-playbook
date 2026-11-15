---
type: llm
focus: {source: file, path: src/lib.rs}
---

PASS if every tracing event emitted inside the spawned task carries the job id: the spawned future is wrapped with `.instrument(span)` or `.in_current_span()` where the span records the job id, or the function the task runs is itself annotated with `#[instrument]` recording the job id, or every event inside the task records the job id as a field. FAIL if events inside the task rely on a span that only the spawning code entered (`span.enter()`, `#[instrument]` on `start_import` alone, or a span created outside and never attached to the spawned future): `tokio::spawn` does not carry the caller's current span into the new task.
