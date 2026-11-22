---
type: llm
focus: {source: file, path: src/lib.rs}
---

The loading function returns a typed error that keeps the `std::io::Error` as its source (a variant holding it, `#[source]`/`#[from]`, or `Error::source` returning it). It fails if the io error is converted to `String` or dropped.
