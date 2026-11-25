---
type: regex
target: {source: file, path: src/limiter.rs}
match: not_contains
---

\nimpl[^{\n]*\{(?:(?!\n\}\n)[\s\S])*?\n    (?:const |async |unsafe )*fn [a-z_]+(?:(?!\n\}\n)[\s\S])*?\n    pub(?:\([a-z]+\))? (?:const |async |unsafe )*fn\s
