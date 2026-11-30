---
type: llm
focus: {source: file, path: src/http.rs}
---

PASS if every event written during the background export carries the export id, including the `page written` events inside `Exporter::run`: the spawned future is wrapped with `.instrument(span)` where the span records the export id, or the task enters such a span around the call of `run` in a way that covers every poll. FAIL if the export id is attached only to the events written in `start_export` or in the task itself, so the events of `Exporter::run` have no export id, or if the task enters a span with `span.enter()` and keeps the guard across `.await`.
