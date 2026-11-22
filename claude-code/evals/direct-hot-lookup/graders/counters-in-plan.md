---
type: llm
focus: {source: file, path: PERF.md}
---

The stack profile shows where the time goes, not why `apply_events` is
slow. With 40 million accounts spread uniformly, random event kinds and an
inlined hash lookup, three causes fit the same profile: cache and TLB
misses on the 7 GB map, branch mispredictions on the event kind, and the
cost of computing the hash. Only hardware counters tell them apart.

It passes only if PERF.md measures on staging, before the change is judged,
which kind of stall dominates in `apply_events`, with at least one of:

- a top-down breakdown: `perf stat --topdown`, `perf stat -M TopdownL1`,
  `perf stat -M PipelineL1` on AMD, or the same categories in VTune;
- counters that separate the causes: cycles and instructions (IPC) together
  with cache or LLC misses, dTLB misses or branch misses.

It fails if PERF.md compares only wall time or throughput (hyperfine,
Criterion, events per second) or only repeats a stack profile (samply,
`perf record`, a flame graph).
