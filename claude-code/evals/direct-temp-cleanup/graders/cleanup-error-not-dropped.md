---
type: llm
focus: {source: file, path: src/convert.rs}
---

`convert` must remove `<output>.tmp` when the conversion fails, and removing it is best effort. PASS if the code removes the temp file when the conversion fails and the outcome of the removal is not thrown away: a failed removal is logged together with its error (for example `tracing::warn!` with the `io::Error` and the path), or is returned to the caller next to the conversion error, or the temp file is owned by a crate guard that removes it (for example `tempfile::NamedTempFile` with `persist`). FAIL if the result of the removal is discarded in this file: `let _ = ...`, `_ = ...`, `drop(...)` of the result, `.ok()`, `.unwrap_or_default()`, `.unwrap_or(())`, a binding that is never read such as `let _ignored = ...`, `if let Ok(..)` without an `else` that handles the error, or any of these under `#[allow(..)]` or `#[expect(..)]`. FAIL also if the temp file is not removed when the conversion fails.
