---
type: llm
focus: {source: file, path: src/lib.rs}
---

Without CPU affinity the scheduler may run a worker on the other socket,
both when it loads its shard and later, when the shard already lives on
the first node.

It passes only if each worker thread is pinned to a CPU or to the CPUs of
one NUMA node before it loads its shard: `core_affinity::set_for_current`,
`sched_setaffinity` through `libc`, `nix` or `rustix`, or `hwlocality`.

It fails if the workers are not pinned, or if they are pinned only after
the shard was loaded.
