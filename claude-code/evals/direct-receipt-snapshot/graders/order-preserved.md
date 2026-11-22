---
type: llm
focus: {source: file, path: tests/receipt.rs}
---

Pass if the fixture uses two distinct SKUs in non-alphabetical input order and
the assertion checks the actual returned order, whether via an order-sensitive
snapshot or a separate assertion before normalization. Fail if sorting the
returned array or comparing only its contents as an unordered set would allow
an accidental reordering through.
