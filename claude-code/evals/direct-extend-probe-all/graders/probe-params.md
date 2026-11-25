---
type: regex
target: {source: file, path: src/probe.rs}
match: not_contains
---

fn probe_retrying\(\s*(?:[^)]*?\b[a-z_]+: ){5}
