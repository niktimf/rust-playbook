---
type: regex
target: {source: file, path: src/subscription.rs}
match: not_contains
---

[{,]\s*[a-z_][a-z0-9_]*: (?:"|&?(?!fn\()[a-z_][a-z0-9_]*(?:::[a-z0-9_]+)*(?:\.|\(|!)|\*(?!const\b|mut\b)[a-z_]|-?\d|None\b|(?:Some|Ok|Err)\(|[A-Z][A-Za-z0-9]+::(?![A-Z][A-Z0-9_]*\b)[A-Za-z_]|[A-Z][A-Za-z0-9]* \{)
