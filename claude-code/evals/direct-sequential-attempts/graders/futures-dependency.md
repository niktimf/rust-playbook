---
type: regex
target: {source: file, path: Cargo.toml}
match: contains
flags: m
---

^\s*futures(?:-util)?\s*=
