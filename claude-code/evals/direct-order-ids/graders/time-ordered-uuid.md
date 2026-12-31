---
type: regex
target: {source: file, path: Cargo.toml}
match: contains
---

uuid[^\n]*"v7"|(^|\n)\s*(ulid|uuid7)\s*=
