---
type: llm
focus: {source: file, path: src/lib.rs}
---

The subscriber in `src/telemetry.rs` writes JSON lines (`tracing_subscriber::fmt().json()`). Its JSON formatter writes an error passed as a `&dyn std::error::Error` field only through the error's `Display`: the sources are dropped, unlike in the text formatter, which adds `error.sources=[...]`. PASS if the event that logs a failed import puts the message of every error in the chain into its fields, so a failure of record 7 shows "failed to save record 7", "the store rejected the record" and "store is full": for example a field built by walking `source()` (a joined string or one field per cause), or the alternate `Display` (`{:#}`) or the `Debug` of an `anyhow::Error` or `eyre::Report` built from the error. FAIL if the failure is logged with the error as a `&dyn std::error::Error` field (`error = &err as &dyn Error`) and nothing else, only through `Display` (`%err`, `{err}`, `err.to_string()`), or only through the derived `Debug` of `ImportError` (it prints `StoreError(Custom { .. })` and drops "the store rejected the record"); FAIL also if a failed import is not logged or is logged more than once.
