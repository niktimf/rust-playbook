---
type: regex
target: trace
match: not_contains
---

"file_path":"[^"]*/home/cwd/tests/(?!reservations\.rs")[\w-]+\.rs"|cat\s*>+\s*(?:\./)?tests/(?!reservations\.rs\b)[\w-]+\.rs
