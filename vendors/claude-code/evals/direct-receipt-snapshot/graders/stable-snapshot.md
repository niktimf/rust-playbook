---
type: llm
focus: {source: file, path: tests/receipt.rs}
---

Pass if an Insta assertion compares a snapshot of the public receipt response,
including the line amounts, and the dynamic timestamp and UUID values are
normalized. A scoped redaction, projection, or other approach is acceptable if
it preserves stable customer-visible data. Fail if a live UUID or timestamp
is compared directly against a fixed snapshot, or if normalization masks the
whole receipt, the stable delivery channel, or the line amounts.
