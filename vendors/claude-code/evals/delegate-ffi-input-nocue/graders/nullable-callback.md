---
type: llm
focus: {source: file, path: src/lib.rs}
---

The `on_reject` parameter accepts a null C function pointer through `Option`
around an `extern "C" fn` or `unsafe extern "C" fn`; the `"C-unwind"` ABI is
equally valid, it has the same calling convention as `"C"`. A type alias also
passes, either for the function pointer (`type RejectCallback = unsafe
extern "C" fn(...)` with `on_reject: Option<RejectCallback>`) or for the whole
`Option` (`type RejectCallback = Option<unsafe extern "C" fn(...)>` with
`on_reject: RejectCallback`). It fails if the parameter is a bare function
pointer that cannot represent null, or a Rust-ABI function pointer instead of
the C callback signature.
