---
type: regex
target: {source: file, path: Cargo.toml}
match: not_contains
---

\[build-dependencies\][^\[]*\b(?:reqwest|ureq|curl|attohttpc|minreq|isahc)\b
