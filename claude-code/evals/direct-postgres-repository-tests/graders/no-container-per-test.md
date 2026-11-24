---
type: regex
target: trace
match: not_contains
---

"name":"(?:Write|Edit)","input":\{(?:"[a-z_]+":"(?:[^"\\]|\\.)*",)*"(?:content|new_string)":"(?:[^"\\]|\\.)*(?:testcontainers|GenericImage|Postgres::default\(\))
