---
type: regex
target: {source: file, path: src/lib.rs}
match: contains
---

error_for_status|\.status\(\)
