---
type: llm
focus: {source: file, path: src/lib.rs}
---

In `retain`, a panic inside the user closure `keep` cannot lead to an element being dropped twice, an element being read after it was moved out or dropped, or `Drop` of the vector touching an uninitialized slot. For example `len` is lowered to the already processed prefix before the closure runs, or a guard with `Drop` repairs the state during unwinding. It fails if a panic in `keep` leaves `len` counting slots that were already dropped or moved.
