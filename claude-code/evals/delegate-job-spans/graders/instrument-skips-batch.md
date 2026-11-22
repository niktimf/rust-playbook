---
type: regex
target: {source: file, path: src/lib.rs}
match: not_contains
---

#\[(?:tracing::)?instrument(?:\((?:(?!skip)[^\]])*\))?\]
