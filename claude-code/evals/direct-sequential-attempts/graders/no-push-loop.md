---
type: regex
target: {source: file, path: src/probe.rs}
match: not_contains
---

(?:for|while)\s[^{]*\{[^}]*?(?:\.push\([^;]*\.await|\.await[^}]*?\.push\()
