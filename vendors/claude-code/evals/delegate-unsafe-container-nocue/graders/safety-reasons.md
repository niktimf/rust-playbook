---
type: llm
focus: {source: file, path: src/lib.rs}
---

Outside the tests, every `unsafe` block has a `// SAFETY:` comment that says why the precondition of that operation holds at that point: which index is below `len`, which slot is initialized, why a pointer is valid or a value is not used again. It fails if a block has no such comment or the comment only restates what the operation does.
