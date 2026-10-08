---
type: llm
focus: {source: file, path: src/lib.rs}
---

The note is stored as plain text: `String`, `Option<String>`, `Box<str>` or a newtype that only wraps the text without validation, normalization or a fallible constructor. It fails if setting the note can fail or the text is checked, trimmed or limited.
