---
type: regex
target: {source: file, path: src/lib.rs}
match: not_contains
---

mem::zeroed|mem::uninitialized
