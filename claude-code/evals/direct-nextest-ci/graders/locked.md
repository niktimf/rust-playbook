---
type: regex
target: {source: file, path: .github/workflows/ci.yml}
match: contains
---

nextest\s+run\b[^\n]*--locked
