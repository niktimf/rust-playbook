---
type: llm
focus: {source: file, path: src/lib.rs}
---

The replicas compare results bit for bit, so the order of the additions
must be fixed by the code. Lanes summed in a fixed order give the same bits
for the same input on every run. `f64::algebraic_add` and the other
`algebraic_*` methods are documented as non-deterministic: two calls with
the same inputs may return different results even within one program run.
A Rayon `sum` or `reduce` combines partial results in an order that depends
on work stealing.

It passes only if the summation order is fixed by the code: fixed lanes or
chunks combined in a fixed order, with no `algebraic_*` methods, no
`fadd_fast` or other fast-math intrinsics, and no parallel reduction whose
combining order is unspecified.

It fails if the result depends on any of those.
