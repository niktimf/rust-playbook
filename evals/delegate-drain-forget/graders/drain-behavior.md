---
type: llm
focus: {source: file, path: src/lib.rs}
---

Preserves new, as_slice, capacity, push, and drain_all public method signatures. Drain is lazy and yields T in order without cloning T. On ordinary completion/drop it drops unconsumed elements exactly once and leaves the original allocation available for Buffer reuse. drain_all and next do not allocate. Standard-library delegation is valid; replacing the operation with an eagerly allocated collection is not.
