---
type: regex
target: {source: file, path: build.rs}
match: contains
---

rerun-if-changed=tests/cases
