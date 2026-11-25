---
type: regex
target: {source: file, path: src/run.rs}
match: not_contains
flags: m
---

async fn probe_all\([^{]*\{\n(?:(?!\}$)[^\n]*\n){30}
