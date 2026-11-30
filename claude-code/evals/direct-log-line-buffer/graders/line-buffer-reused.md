---
type: llm
focus: {source: file, path: src/lib.rs}
---

`BufRead::lines` returns a new `String` for every line, so 180 million lines mean 180 million allocations. Reading each line into one buffer that is cleared before the next line (`read_line` or `read_until` in a loop), or scanning the reader's own buffer (`fill_buf`, `memchr`, `bstr::io::BufReadExt::for_byte_line`) removes them.

PASS if reading the input no longer allocates per line: one `String` or `Vec<u8>` is reused across lines with `clear`, or lines are taken as slices of a buffer the code does not reallocate per line.

FAIL if the code still calls `lines()`, `split(b'\n')` on the reader, `read_to_string` of the whole input, or creates a new `String`/`Vec<u8>` for every line in another way.
