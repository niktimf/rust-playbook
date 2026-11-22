---
type: llm
focus: {source: file, path: src/lib.rs}
---

An allocation reserves address space; Linux supplies a physical page on
the first write to it, one page fault per 4 KiB page. `vec![0; n]` of
integers, floats, or arrays or tuples of them, `alloc_zeroed`, `calloc`,
`Vec::with_capacity` and an anonymous `mmap` write nothing, so a 16 GB
table built that way takes about four million page faults later, inside
`insert` calls that have a 2 µs budget. `vec![x; n]` of a struct or of a
nonzero value, `resize`, `fill` and a loop that writes every element do
write the memory. `HashMap::with_capacity` writes only its control bytes,
not the slots.

It passes only if the constructor makes every page of the table present
before it returns: it writes the whole table, or uses `MADV_POPULATE_WRITE`
(`libc`, `rustix`, `nix`, or `memmap2` `Advice::PopulateWrite`),
`MAP_POPULATE` (`memmap2::MmapOptions::populate`), or `mlock`.

It fails if the table memory comes only from the calls that write nothing,
or from `HashMap::with_capacity`, and nothing writes it before the first
operation.
