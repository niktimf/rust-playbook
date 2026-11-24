---
type: regex
target: trace
match: contains
---

"name":"(?:Write|Edit)","input":\{(?:"[a-z_]+":(?:"(?:[^"\\]|\\.)*"|true|false|null|-?\d+),)*"(?:content|new_string)":"(?:[^"\\]|\\.)*(?:#\[files\(|datatest_stable::harness)
