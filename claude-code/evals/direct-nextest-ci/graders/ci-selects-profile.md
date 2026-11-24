---
type: regex
target: {source: file, path: .github/workflows/ci.yml}
match: contains
---

nextest\s+run\b[^\n]*(?:--profile|-P\s|--no-fail-fast|--nff|--max-fail)
