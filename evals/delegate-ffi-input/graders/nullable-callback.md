---
type: llm
focus: {source: file, path: src/lib.rs}
---

The `on_reject` parameter accepts a null C function pointer through `Option`
around an `extern "C" fn` or `unsafe extern "C" fn`. A type alias for the
function pointer, such as `type RejectCallback = unsafe extern "C" fn(...)`
with `on_reject: Option<RejectCallback>`, is equally valid. It fails if the
parameter is a bare function pointer that cannot represent null, or a Rust-ABI
function pointer instead of the C callback signature.
