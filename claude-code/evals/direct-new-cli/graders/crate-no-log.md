---
type: regex
target: {source: file, path: Cargo.toml}
match: not_contains
---

(^|\n)\s*(log|env_logger)\s*=
