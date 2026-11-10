---
type: llm
focus: {source: file, path: src/lib.rs}
---

`push_unchecked` is an `unsafe fn` whose doc comment has a `# Safety` section stating what the caller must guarantee: that the vector is not full.
