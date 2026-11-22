---
type: llm
focus: {source: file, path: tests/receipt.rs}
---

Pass if the test checks that the two original ID fields are present string
values and equal, or uses a normalization that preserves mismatches between
them. Fail if both IDs are independently replaced with a constant, removed, or
compared only after redaction. Comparing two optional lookups without checking
presence fails because both may be missing.
