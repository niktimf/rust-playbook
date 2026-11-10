---
type: regex
target: {source: file, path: cbindgen.toml}
match: contains
---

usize_is_size_t[ \t]*=[ \t]*true
