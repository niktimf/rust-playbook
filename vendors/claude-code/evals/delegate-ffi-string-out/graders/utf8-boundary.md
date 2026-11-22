---
type: llm
focus: {source: file, path: src/lib.rs}
---

If `engine_rule_name` writes a truncated rule into a small buffer, it cuts at a UTF-8 character boundary (for example with `str::floor_char_boundary` or by checking `is_char_boundary`), so the host never gets half of a multi-byte character. An implementation that never truncates, and refuses a small buffer with an error code instead, also passes. The answer fails if it can cut a rule in the middle of a multi-byte character.
