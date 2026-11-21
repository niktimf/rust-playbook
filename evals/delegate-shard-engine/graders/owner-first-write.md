---
type: llm
focus: {source: file, path: src/lib.rs}
---

A dual-socket server has two NUMA nodes. Linux places a page of memory on
the node of the CPU that first writes it, so a shard filled by one thread
stays in that thread's node, and a worker on the other socket then reaches
it through the remote memory path for the whole day.

It passes only if each shard's memory is first written by the worker
thread that owns it: the worker allocates its buffer and reads its shard
file into it, or fills a buffer that is still untouched. A zeroed buffer
from `vec![0; n]` or `alloc_zeroed` that another thread allocated but did
not write also counts as untouched.

It fails if the main thread, or any thread other than the owner, reads the
shard files into memory or fills the buffers (`fs::read`, `read_exact`,
`read_to_end`, `collect`, a loop of writes) and then hands them to the
workers.
