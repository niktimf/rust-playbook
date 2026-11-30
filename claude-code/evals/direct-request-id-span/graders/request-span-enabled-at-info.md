---
type: llm
focus: {source: file, path: src/http.rs}
---

The subscriber in `src/telemetry.rs` filters at `info`. `TraceLayer::new_for_http()` creates its request span with `DefaultMakeSpan`, whose level is `DEBUG`, so under the `info` filter that span is disabled and its fields never reach the `INFO` events of the handler. PASS if the span that carries `request_id` is created at `INFO` level or above: a `make_span_with` closure with `tracing::info_span!` (or `span!(Level::INFO, ..)`), or `DefaultMakeSpan::new().level(Level::INFO)` together with a way to put the request id on it; or if every event of the handler records `request_id` itself. FAIL if `request_id` lives only on a span created at `DEBUG` or `TRACE` (the default `DefaultMakeSpan`, `debug_span!`, `trace_span!`), or if the code records `request_id` with `Span::current().record` into a span that does not declare it.
