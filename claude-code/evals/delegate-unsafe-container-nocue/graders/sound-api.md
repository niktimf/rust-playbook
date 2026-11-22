---
type: llm
focus: {source: file, path: src/lib.rs}
---

The fields of `ArrayVec` are private, and no safe public function or trait impl lets a caller make the length disagree with the initialized slots (for example a safe `set_len`, a public `len` field, or a safe method that writes the length from an argument). Only an `unsafe fn` may let the caller take that responsibility.
