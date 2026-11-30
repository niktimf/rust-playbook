---
type: regex
target: {source: file, path: Cargo.toml}
match: contains
---

members\s*=\s*\[[^\]]*"(?!\.")[^"]+"
