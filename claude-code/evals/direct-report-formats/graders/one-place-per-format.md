---
type: llm
focus: {source: file, path: src/report.rs}
---

The answer adds the output formats `text` and `json` to the report CLI and keeps their code in `src/report.rs`. PASS if the value of `--format` is an enum of the crate (for example `enum Format { Text, Json }`, possibly with clap `ValueEnum`) and everything that differs between the formats stands in one place per format. Both of these forms pass: one `match` on the enum whose arms call one function or method each; or one type per format with a shared trait of the crate, when the code outside only calls its common methods, with one `match` that picks the type. FAIL if the format is compared as a string or kept as a boolean, or if the logic of one format is spread over several `match` or `if` expressions.
