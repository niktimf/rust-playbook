---
type: regex
target: {source: file, path: src/lib.rs}
match: contains
---

^(?![\s\S]*BufWriter)[\s\S]|\.(?:flush|into_inner)\(\)
