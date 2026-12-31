---
type: llm
focus: {source: file, path: src/lib.rs}
---

PASS if the event that logs a failed import records the error so that its causes are kept: the error is passed as a `dyn std::error::Error` field (for example `error = &err as &dyn std::error::Error`; the crate sets up no subscriber, and the text format of `tracing-subscriber` prints the causes of such a field, only its JSON format does not), or the code walks `source()` and records each cause, or it records the `Debug` form of an error type whose `Debug` includes the causes. FAIL if the failure is logged only through the error's `Display` (`%err`, `{err}`, `err.to_string()`), which drops "the store rejected the record" and "store is full", or if a failed import is not logged at all, or is logged more than once.
