---
type: llm
focus: {source: file, path: src/lib.rs}
---

The path text is parsed into a dedicated order id type (for example `OrderId`). The lookup function may take the raw path segment as its parameter, as the task requires. It fails if the text is parsed directly into a raw `u64` with no id type.
