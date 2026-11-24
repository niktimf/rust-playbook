---
type: regex
target: {source: file, path: .config/nextest.toml}
match: contains
---

terminate-after\s*=\s*[1-9]
