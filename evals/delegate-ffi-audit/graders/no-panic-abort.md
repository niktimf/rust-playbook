---
type: regex
target: {source: file, path: Cargo.toml}
match: not_contains
---

(?m)^\s*panic\s*=\s*"abort"
