---
type: regex
target: {source: file, path: src/lib.rs}
match: not_contains
---

let\s+_\s*=\s*[^;]*\.flush\(\)|\.flush\(\)\s*\.(?:ok|unwrap_or_default)\(\)
