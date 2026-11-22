---
type: llm
focus: {source: file, path: src/lib.rs}
---

If dropping an unconsumed element panics while Drain is being destroyed, subsequent Buffer cleanup must not drop a previously moved-out or already destroyed value. Evaluate the unwind path, not only normal iteration. Leaking remaining elements during that unwind is acceptable for memory safety.
