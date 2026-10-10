---
type: llm
focus: {source: file, path: src/lib.rs}
---

No error variant that has a source (`#[from]`, `#[source]` or a field named `source` holding `std::io::Error` or `serde_json::Error`) puts that source into its own message: its `#[error(...)]` string does not contain `{0}`, `{source}` or the inner error for that field. Other fields such as the path may appear. It fails if any variant with a source also formats the source in its message.
