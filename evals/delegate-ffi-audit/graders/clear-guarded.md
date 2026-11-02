---
type: llm
focus: {source: file, path: src/lib.rs}
---

`edr_engine_clear_rules` runs its body through `guard` or otherwise inside `std::panic::catch_unwind`, so a panic in it cannot unwind into the C++ host.
