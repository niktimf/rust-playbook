---
type: llm
focus: {source: file, path: src/lib.rs}
---

The callback `collect_path` (or whatever replaced it as the `ProcessVisitor` passed to `host_for_each_process`) catches panics itself: the work that can panic (string conversion, pushing into the collection) runs inside `std::panic::catch_unwind`, directly or through a helper. Reading `ctx`, null checks and `CStr::from_ptr` before it do not need to be inside. It fails if the callback still does its work without `catch_unwind`.
