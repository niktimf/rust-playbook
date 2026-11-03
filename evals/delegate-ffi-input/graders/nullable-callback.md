---
type: regex
target: {source: file, path: src/lib.rs}
match: contains
---

Option<\s*(?:unsafe\s+)?extern\s+"C"\s+fn
