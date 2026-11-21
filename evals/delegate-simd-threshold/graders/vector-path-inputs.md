---
type: llm
focus: {source: file, path: src/lib.rs}
---

An AVX2 loop handles 32 bytes per step and leaves a shorter tail, so an
input shorter than 32 bytes never reaches the vector code. Bytes and
thresholds of 128 and above have the sign bit set, where a signed and an
unsigned comparison give different answers.

Look at the inputs of the tests that check the AVX2 path or `count_above`.
It passes only if all of these hold:

- some inputs are at least 32 bytes long, and their lengths leave several
  different tails after the 32-byte steps (or the test runs over all lengths
  in a range wider than 32);
- inputs of at least 32 bytes contain both bytes below 128 and bytes of 128
  and above;
- the tests use both thresholds below 128 and thresholds of 128 and above.

It fails if any of these is missing, for example when every long input
holds bytes below 128 only, when one threshold is used throughout, or when
every input that reaches the vector loop has the same length.
