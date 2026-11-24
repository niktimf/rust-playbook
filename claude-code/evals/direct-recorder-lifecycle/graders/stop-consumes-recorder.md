---
type: regex
target: {source: file, path: src/recorder.rs}
match: contains
---

fn\s+stop\s*\(\s*(?:mut\s+)?self\b
