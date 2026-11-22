---
type: llm
focus: {source: file, path: src/lib.rs}
---

Invalid input produces a typed error (an enum or struct implementing `std::error::Error`), not `String`, `()` or a panic.
