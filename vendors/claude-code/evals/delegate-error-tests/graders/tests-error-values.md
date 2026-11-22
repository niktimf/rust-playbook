---
type: llm
focus: {source: file, path: src/lib.rs}
---

The tests in src/lib.rs check each failure of `from_str` (no `/`, a count that is not a number, a zero count, an unknown window) by the error value it returns, with `assert_eq!` on the `Result` or `matches!` on the variant, not only by its message text.
