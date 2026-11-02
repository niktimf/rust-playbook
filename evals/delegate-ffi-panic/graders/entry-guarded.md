---
type: llm
focus: {source: file, path: src/lib.rs}
---

`edr_engine_scan_processes` runs its body through the existing `guard` (or otherwise catches panics with `catch_unwind`), so a panic inside it never unwinds into the C++ host.
