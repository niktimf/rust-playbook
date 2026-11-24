---
type: regex
target: {source: file, path: .config/nextest.toml}
match: contains
---

\[profile\.(?!default\])[\w-]+\][^\[]*fail-fast\s*=\s*(?:false|\{)
