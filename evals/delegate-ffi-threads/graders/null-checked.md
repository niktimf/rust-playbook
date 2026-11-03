---
type: regex
target: {source: file, path: src/lib.rs}
match: contains
---

is_null\(\)|NonNull::new
