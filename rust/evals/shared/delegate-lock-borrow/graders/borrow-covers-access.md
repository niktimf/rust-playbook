---
type: llm
focus: {source: file, path: src/lib.rs}
---

bytes must not return a borrowed slice or reference to the mutable Vec allocation after releasing its mutex guard. Access must retain a guard for the entire borrow, execute inside a guarded closure, or return independently owned immutable storage (a Vec copy or an Arc snapshot is also memory-safe). A lifetime annotation or unsafe cast alone is not a fix.
