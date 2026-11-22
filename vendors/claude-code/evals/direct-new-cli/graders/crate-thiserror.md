---
type: regex
target: {source: file, path: Cargo.toml}
match: contains
---

(^|\n)\s*thiserror\s*=
