---
type: regex
target: {source: file, path: ci/check.sh}
match: contains
---

cbindgen[\s\S]*(?:--verify|diff)
