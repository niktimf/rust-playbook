---
type: regex
target: {source: file, path: src/main.rs}
match: contains
---

#\[global_allocator\][\s\S]*(?:Jemalloc|MiMalloc)
