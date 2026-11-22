---
type: regex
target: {source: file, path: Cargo.toml}
match: contains
---

clap\s*=\s*\{[^}]*"derive"|dependencies\.clap\](?:(?!\n\[)[\s\S])*"derive"
