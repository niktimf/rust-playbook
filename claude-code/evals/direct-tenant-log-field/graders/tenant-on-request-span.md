---
type: llm
focus: {source: file, path: src/http.rs}
---

PASS if the `tenant` value reaches the `request` span that the trace layer creates, so that the response event of the trace layer carries it: the span built in `make_span_with` declares a `tenant` field up front (`tenant = tracing::field::Empty` or `field::Empty`), and `get_report` records the tenant into that span after the key lookup (`Span::current().record("tenant", ...)` or a handle to the same span); or `make_span_with` itself resolves the tenant and creates the span with the `tenant` field. FAIL if `record("tenant", ...)` is called on a span that did not declare `tenant` when it was created (`tracing` silently ignores such a call), or if the tenant is attached only to a new span created in the handler or to individual events, so the response event of the trace layer has no `tenant`.
