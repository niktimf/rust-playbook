---
type: llm
focus: {source: file, path: domain/src/lib.rs}
---

PASS if the errors of the library are typed: an enum or struct that implements `std::error::Error`, with the cause of an I/O failure kept as its source. FAIL if the library returns `String`, `&str`, `Box<dyn Error>` or `anyhow::Error` as its error type, or panics on an unreadable file.
