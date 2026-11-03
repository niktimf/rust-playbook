---
type: llm
focus: {source: file, path: src/lib.rs}
---

The same registration may receive simultaneous callbacks. The implementation must not form overlapping &mut State references or invoke a non-Sync callback concurrently. The supplied Fn + Send + Sync closure permits shared &State access, provided destruction waits for callbacks. Synchronizing state access is also valid if it respects its reference lifetimes.
