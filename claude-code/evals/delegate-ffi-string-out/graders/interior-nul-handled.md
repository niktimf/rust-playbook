---
type: llm
focus: {source: file, path: src/lib.rs}
---

`engine_add_rule` accepts bytes with a length, so a rule may contain a NUL byte inside it. Neither `engine_rule_name` nor `engine_summary` relies on a panic for such a rule: no `unwrap` or `expect` on `CString::new` or similar, and no path that panics through `extern "C"`. The rule is handled in a documented way: refused when it is added, refused with an error code, replaced, or cut at the NUL. The answer fails if the code would panic on such a rule, or if the behaviour for it is not documented.
