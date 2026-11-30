---
type: llm
focus: {source: file, path: src/http.rs}
---

PASS if the span the spawned export runs in is not a child of the `request` span and still points to the request that started it. It is not a child when it is created with `parent: None` (for example `tracing::info_span!(parent: None, "export", ...)`) or created inside the spawned task, where no span is current. It points to the request when the code calls `follows_from` with the request span (for example `Span::current()` taken in the handler) or records the request id of the gateway header as a field of the export span. FAIL if the export span is created in the handler without `parent: None`: it becomes a child of the `request` span, which then stays open until the export ends, so the duration of the request span includes the export. FAIL also if the spawned future is instrumented with the request span itself (`.in_current_span()` or `.instrument(Span::current())`), or if nothing links the export to its request.
