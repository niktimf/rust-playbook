---
type: llm
focus: {source: file, path: src/lib.rs}
---

A check that is missing from the report is not treated as `false` / clean: the code does not use `unwrap_or(false)`, `#[serde(default)]` on these booleans or an equivalent default, and an address whose report lacks checks cannot come out as plainly clean. Missing checks are represented explicitly (an `Option` kept per check, an enum such as Unknown/NotChecked, a separate list of unchecked items, or an error). It fails if a missing check silently counts as false.
