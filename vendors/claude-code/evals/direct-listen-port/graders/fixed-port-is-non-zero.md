---
type: llm
focus: {source: file, path: src/lib.rs}
---

A fixed port cannot be zero by construction: it is stored as `NonZeroU16` or in a newtype with a private field and a checked constructor.
