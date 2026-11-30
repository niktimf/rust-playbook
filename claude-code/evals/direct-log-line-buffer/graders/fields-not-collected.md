---
type: llm
focus: {source: file, path: src/lib.rs}
---

`Summary::record` collects every field of a line into a `Vec<&str>` only to read two of them, which is the second allocation per line in the profile.

PASS if extracting the status and size of a line allocates nothing: the fields are reached with `split(..).nth(..)`, `splitn`, `rsplit`, a fixed-size array or a scan over bytes, and no `Vec`, `String` or `to_owned`/`to_string` is created per line.

FAIL if a line's fields are still collected into a `Vec` (or `SmallVec` that spills for a normal line), or any other per-line allocation remains in the parsing of fields.
