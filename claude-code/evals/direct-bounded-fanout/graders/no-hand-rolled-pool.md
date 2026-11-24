---
type: regex
target: {source: file, path: src/sync.rs}
match: not_contains
---

Semaphore|JoinSet|mpsc::|chunks\(
