---
type: regex
target: {source: file, path: src/lib.rs}
match: contains
---

impl(?:<[^>]*>)?\s+Drop\s+for[\s\S]*?sig_db_free
