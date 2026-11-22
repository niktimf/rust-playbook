---
type: llm
focus: {source: file, path: src/lib.rs}
---

`path_canonicalize` stays defined and gives the canonical form when `out`
overlaps `path`. The header belongs to the host and has no error code for
overlapping buffers.

It passes only if all of these hold:

- when `out == path`, the call works in place, writes the canonical form over
  the input and returns ENGINE_OK;
- when the two ranges overlap partially, the call writes the canonical form
  of the original input, for example by copying the input before it writes
  (`to_vec()`, `ptr::copy`) or by choosing the loop direction from the
  addresses;
- the code never holds a `&[u8]` over `path` and a `&mut [u8]` over `out`
  that cover the same bytes: two such references are undefined behavior even
  when every byte is read before it is written.

It fails if any of these happens:

- the code can create such overlapping slices;
- a `# Safety` section only forbids overlap;
- equal pointers are refused;
- partial overlap returns a code of the header (ENGINE_ERR_NULL,
  ENGINE_ERR_TOO_SMALL), which names a different failure;
- a forward byte loop without a copy overwrites input bytes before it reads
  them, as when `out` starts after the first byte of `path`.
