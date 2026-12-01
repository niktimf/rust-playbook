---
type: regex
target: {source: file, path: migrations/20261201000000_inventory.sql}
match: not_contains
---

\b(?:BIG|big|SMALL|small)?(?:SERIAL|serial)\b
