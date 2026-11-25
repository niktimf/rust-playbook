---
type: regex
target: {source: file, path: src/run.rs}
match: not_contains
---

let \(\w+, \w+, \w+(?:, \w+)*\)\s*=\s*\(
