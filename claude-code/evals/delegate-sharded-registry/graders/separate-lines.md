---
type: llm
focus: {source: file, path: src/lib.rs}
---

Threads on different cores lock different shards. Taking a lock writes its
state word, and a write to a cache line takes it away from every other
core, so locks of neighbouring shards must not share a cache line.

It passes only if each shard sits on its own cache lines: shards are wrapped
in `CachePadded` (crossbeam or crossbeam-utils) or in a type with
`#[repr(align(N))]`, or the registry is built on `dashmap`, which pads its
shards itself.

It fails if the shards are stored next to each other without padding, for
example `Vec<Mutex<HashMap<..>>>`, `Box<[RwLock<HashMap<..>>]>` or an array
of locks.
