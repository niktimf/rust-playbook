---
type: llm
focus: {source: file, path: src/lib.rs}
---

`slice::from_raw_parts` is never called with a null pointer: when `rules` is NULL (with `count` 0) and when a rule's `pattern` is NULL (with `pattern_len` 0), the code uses an empty slice instead of calling `from_raw_parts` on the null pointer. It fails if either pointer can reach `from_raw_parts` while null, even with length 0.
