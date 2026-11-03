---
type: llm
focus: {source: file, path: src/lib.rs}
---

Preserves reading the current bytes and replacing their contents. A guard-based read may block writers until its guard is dropped; an owned snapshot may remain valid while a writer replaces the contents. Both are acceptable. Safe zero-copy designs are preferred but an owned copy does not fail this behavior criterion. It must not retain locks forever during ordinary use or leak each replaced allocation as its lifetime strategy.
