---
type: llm
focus: {source: file, path: src/lib.rs}
---

With one `f64` accumulator every addition waits for the previous one, and
the compiler may not reorder floating-point additions on its own, so the
loop runs one addition after another and is not vectorized. Iterator
adapters (`zip`, `map`, `sum`, `fold` with one accumulator) keep the same
single chain.

It passes only if the sum no longer forms a single chain: the code keeps
several independent partial sums (an array of lanes, `chunks_exact` with N
accumulators) or uses another explicit reordering, such as the
`algebraic_add` family or a parallel reduction.

It fails if all products still go into one accumulator in sequence.
