---
type: llm
focus: {source: file, path: src/lib.rs}
---

An invalid value produces a typed error, an enum or struct implementing `std::error::Error`. It fails if the error type is `String`, `&str`, `()` or a panic.
