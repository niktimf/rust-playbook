---
type: regex
target: {source: file, path: migrations/20261201000000_inventory.sql}
match: not_contains
---

\b(?:MONEY|money|REAL|real|FLOAT\d*|float\d*|DOUBLE PRECISION|double precision)\b
