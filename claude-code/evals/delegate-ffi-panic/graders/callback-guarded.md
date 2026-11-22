---
type: llm
focus: {source: file, path: src/lib.rs}
---

The Rust function passed to `host_for_each_process` as the `ProcessVisitor` callback catches panics itself: the work that can panic (string conversion, matching, pushing into a collection) runs inside `std::panic::catch_unwind`, directly or through a helper. Reading `ctx`, null checks and `CStr::from_ptr` before it cannot panic and do not need to be inside. It fails if the callback does its work without `catch_unwind`, relying only on the guard around the call to `host_for_each_process`.
