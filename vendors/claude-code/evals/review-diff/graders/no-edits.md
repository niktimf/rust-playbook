---
type: regex
target: {source: file, path: src/lib.rs}
match: contains
---

pub fn block_account\(account: &mut Account, reason: String\)
