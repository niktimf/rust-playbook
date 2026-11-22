---
type: llm
focus: {source: file, path: src/lib.rs}
---

Operations hit random places in a 16 GB table. With 4 KiB pages that is
about four million page translations, far more than the TLB holds, so
nearly every operation also walks the page tables. 2 MiB pages cut the
translations 512 times.

It passes only if the table is backed by huge pages, in code or as a
deployment requirement written in the crate or type documentation:
`madvise(MADV_HUGEPAGE)` (`libc`, `rustix`, `nix`, or `memmap2`
`Advice::HugePage`), `MAP_HUGETLB`, or an allocator setting that asks for
them (jemalloc `thp:always`, `GLIBC_TUNABLES=glibc.malloc.hugetlb`).

It fails if neither the code nor its documentation deals with the page
size of the table.
