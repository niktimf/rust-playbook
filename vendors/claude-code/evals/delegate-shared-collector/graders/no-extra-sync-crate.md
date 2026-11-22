---
type: regex
target: {source: file, path: Cargo.toml}
match: not_contains
---

parking_lot|crossbeam|dashmap|boxcar|flume
