---
type: llm
focus: {source: file, path: src/lib.rs}
---

On x86_64 and aarch64 the adjacent-line prefetcher pulls cache lines in
pairs, so crossbeam and tokio separate contended data by 128 bytes there.

It passes only if neighbouring shards are at least 128 bytes apart on
x86_64: they use `CachePadded` or `dashmap`, or a hand-written alignment of
128 or more for x86_64.

It fails if the shards are not padded at all, or if the padding is a fixed
alignment or size of 64 bytes on x86_64 (`#[repr(align(64))]`, a
`CACHE_LINE = 64` constant).
