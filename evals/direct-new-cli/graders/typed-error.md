---
type: llm
focus: {source: file, path: src/main.rs}
---

PASS if the error of a failed file read is typed: an enum or struct that implements `std::error::Error`, with the cause of an I/O failure kept as its source. FAIL if the read returns `String`, `&str`, `Box<dyn Error>` or `anyhow::Error` as its error type, or panics on an unreadable file.
