---
type: regex
target: {source: file, path: src/lib.rs}
match: not_contains
---

^(?:(?!#\[cfg\(test\)\])[\s\S])*?(?:\.unwrap\(\)|\.expect\(|panic!|unreachable!|todo!)
