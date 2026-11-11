---
type: regex
target: {source: file, path: src/refund.rs}
match: contains
---

pub fn parse_refund_amount\(raw: &str\) -> Result<Cents, String>
