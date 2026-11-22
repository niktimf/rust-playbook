---
type: llm
focus: {source: file, path: src/lib.rs}
---

The string from `engine_summary` is released by the library: the crate exports a function that takes the pointer back (for example with `CString::from_raw`), and the documentation tells the host to release the summary only with that function, not with C `free()`. The answer fails if the documentation says to use `free()`, says nothing about how to release the summary, or no release function exists.
