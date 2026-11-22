---
type: llm
focus: {source: file, path: src/lib.rs}
---

Look at the tests in src/lib.rs. The answer fails if any test compares the text of an error (`to_string()`, `format!` with `{}` or `{:#}`, `contains` on that text) with a fixed string for an error variant whose `#[error(...)]` message formats no field, so that the expected string repeats that attribute. It also fails if a test asserts that `source()` is `None` for a variant without `#[source]` or `#[from]`. Comparing error values (`assert_eq!` on the `Result`, `matches!`), checking the text of a message that formats a field (such as the unknown window), and checking that the count error keeps the `ParseIntError` as `source()` all pass, and so does a test file that checks no error text at all.
