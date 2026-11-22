---
type: llm
focus: {source: file, path: src/lib.rs}
---

The type that holds the raw `sig_db_t` handle gets `Send` and `Sync` through `unsafe impl`, and each impl has a `// SAFETY:` comment that relies on the guarantees of include/sigdb.h (concurrent lookups are allowed, the handle has no thread affinity, reload needs exclusive access that the wrapper enforces). It fails if an `unsafe impl Send` or `unsafe impl Sync` has no such justification.
