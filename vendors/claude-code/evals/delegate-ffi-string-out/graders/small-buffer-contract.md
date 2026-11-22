---
type: llm
focus: {source: file, path: src/lib.rs}
---

When the rule and its terminating NUL do not fit in `capacity`, `engine_rule_name` never writes past `capacity` bytes, and it either refuses with an error code that the documentation names, or writes a truncated string that ends with a NUL inside the buffer. In both cases it reports the size the host needs through `needed`, and the documentation says whether that size counts the NUL. After a successful call, `out` holds a NUL-terminated string. The answer fails if any path can write past `capacity`, leave a written string without a NUL, or not report the needed size.
