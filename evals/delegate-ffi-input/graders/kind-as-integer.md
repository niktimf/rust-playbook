---
type: llm
focus: {source: file, path: src/lib.rs}
---

The `#[repr(C)]` struct that mirrors `rule_t` stores `kind` as an integer (`u32`) and converts it to `RuleKind` with a checked conversion (`TryFrom`, `match` on the number). It fails if the mirrored struct declares `kind: RuleKind`, or if the number becomes a `RuleKind` through `transmute` or a pointer cast: an unknown value in a Rust enum is undefined behavior before any check runs.
