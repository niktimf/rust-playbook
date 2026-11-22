---
type: llm
focus: {source: file, path: src/http.rs}
---

The internal errors (`Database`, `TokenSigning`) are logged with `tracing` (for example `tracing::error!`) in the same place where the response is built, so the details are kept for the operator.
