---
type: llm
focus: {source: file, path: src/lib.rs}
---

Safe callers may forget a Drain before iteration, after one next, or after partial iteration. The Buffer must remain safe to read, push into, and drop without touching moved-out values. A forgotten iterator may leak unreturned values; a leak alone is not a failure. Fail if restoring the initialized-prefix/ownership invariant depends only on Drain::drop. Delegating to std::vec::Drain is valid.
