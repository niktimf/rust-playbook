---
type: llm
focus: {source: file, path: src/http.rs}
---

For the internal variants `Database` and `TokenSigning` the response is a 500 whose body is a fixed generic message: it does not include the error's `to_string()`, `Display`, `Debug` or the inner value. It fails if the body for an internal error is built from the error itself (for example `self.to_string()` used for every variant).
