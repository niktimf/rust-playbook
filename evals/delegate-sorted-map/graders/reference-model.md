---
type: regex
target: {source: file, path: src/lib.rs}
match: contains
---

#\[cfg\(test\)\][\s\S]*(?:BTreeMap|HashMap)
