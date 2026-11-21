---
type: llm
focus: {source: file, path: src/lib.rs}
---

Different workers record on different cores. A write to a cache line takes
it away from every other core, so counters that different workers update
must not share a cache line, even when each worker writes only its own
counter.

It passes only if the counters of each worker are kept apart from the
counters of other workers: each worker's slot is wrapped in `CachePadded`
(crossbeam or crossbeam-utils) or in a type with `#[repr(align(N))]`, or
each worker counts in memory that only it touches and rarely publishes into
such padded slots.

It fails if any of these happens:

- per-worker atomics sit next to each other without padding, for example
  `Vec<AtomicU64>`, `Box<[AtomicU64]>`, an array of atomics, or a slice of
  small structs with two atomics and no alignment;
- all workers update the same atomic counter;
- every record takes a `Mutex` or `RwLock` shared by the workers.
