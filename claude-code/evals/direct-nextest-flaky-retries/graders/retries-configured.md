---
type: regex
target: {source: file, path: .config/nextest.toml}
match: contains
---

\bretries\s*=\s*(?:[1-9]|\{)
