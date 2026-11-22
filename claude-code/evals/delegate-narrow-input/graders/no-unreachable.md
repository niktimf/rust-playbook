---
type: regex
target: {source: file, path: src/lib.rs}
match: not_contains
---

^(?:(?!#\[cfg\(test\)\])[\s\S])*?(?:unreachable!|panic!|\.expect\(|\.unwrap\()
