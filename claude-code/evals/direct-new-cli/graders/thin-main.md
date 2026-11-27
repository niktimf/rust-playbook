---
type: regex
target: {source: file, path: src/main.rs}
match: not_contains
---

std::fs|\bfs::|File::(?:open|create)|read_to_string|#\[test\]|(?:enum|struct)\s+\w*Error\b|tracing_subscriber|ExitCode::from
