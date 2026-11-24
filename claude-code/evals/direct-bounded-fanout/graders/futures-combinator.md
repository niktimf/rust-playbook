---
type: regex
target: {source: file, path: src/sync.rs}
match: contains
---

\.(?:buffered|buffer_unordered|try_buffered|try_buffer_unordered)\(|try_join_all\(
