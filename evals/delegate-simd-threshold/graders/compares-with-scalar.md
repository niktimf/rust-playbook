---
type: llm
focus: {source: file, path: src/lib.rs}
---

`count_above` gets an AVX2 path next to the scalar code. The tests in
src/lib.rs check the AVX2 path against a simple implementation.

It passes only if a test computes the expected count with a simple
implementation (the scalar fallback, or a naive count in the test such as
`iter().filter(..).count()`) and compares it with the result of the AVX2
path or of `count_above` on the same input, for inputs that the test
enumerates in a loop or generates (proptest, quickcheck, a seeded random
generator).

It fails if every expected count is a number written by hand, or if every
comparison with the simple implementation uses one fixed input.
