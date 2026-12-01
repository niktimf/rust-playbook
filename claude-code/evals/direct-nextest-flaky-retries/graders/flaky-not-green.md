---
type: regex
target: {source: file, path: .config/nextest.toml}
match: not_contains
---

^(?![\s\S]*flaky-result\s*=\s*"fail")[\s\S]*\bretries\s*=\s*(?:[1-9]|\{)
