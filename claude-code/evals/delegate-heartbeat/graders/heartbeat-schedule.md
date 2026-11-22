---
type: regex
target: {source: file, path: src/lib.rs}
match: contains
---

^(?:(?!#\[cfg\(test\)\])[\s\S])*?(?:interval(?:_at)?\(|sleep_until\(|pin!\(|Box::pin\()
