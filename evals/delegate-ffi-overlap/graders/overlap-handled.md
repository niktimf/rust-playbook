---
type: llm
focus: {source: file, path: src/lib.rs}
---

`path_canonicalize` stays defined when `out` overlaps `path`, for example when the host canonicalizes in place and passes one buffer for both. It passes if the code compares the two address ranges before it creates slices and returns an error code on overlap, or if it never holds a `&[u8]` over `path` and a `&mut [u8]` over `out` at the same time (for example, it reads and writes each byte through raw pointers, which also supports working in place). It fails if it can create a shared slice from `path` and a mutable slice from `out` over overlapping memory: two such references over the same bytes are undefined behavior even when every byte is read before it is written. A `# Safety` section that only forbids overlap does not pass this criterion.
