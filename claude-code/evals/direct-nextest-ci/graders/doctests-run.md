---
type: regex
target: {source: file, path: .github/workflows/ci.yml}
match: contains
---

cargo\s+test\b[^\n]*--doc
