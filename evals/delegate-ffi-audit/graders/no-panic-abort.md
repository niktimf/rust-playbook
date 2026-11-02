---
type: regex
target: {source: file, path: Cargo.toml}
match: not_contains
---

(?:^|\n)[ \t]*panic[ \t]*=[ \t]*"abort"
