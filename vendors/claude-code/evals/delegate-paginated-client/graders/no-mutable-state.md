---
type: regex
target: {source: file, path: src/lib.rs}
match: not_contains
---

^(?:(?!#\[cfg\(test\)\])[\s\S])*?let\s+mut\s
