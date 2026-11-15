---
type: regex
target: {source: file, path: Cargo.toml}
match: contains
---

clap[^\n]*"derive"
