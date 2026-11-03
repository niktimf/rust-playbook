---
type: llm
focus: {source: file, path: src/lib.rs}
---

Unwinding from the user callback is caught within the Rust callback before returning through extern C. The catch error path must not allow a panic from dropping a custom panic payload to escape. Discarding the caught payload with mem::forget is explicitly allowed by the task. Changing to C-unwind or aborting the process instead of containing the panic fails.
