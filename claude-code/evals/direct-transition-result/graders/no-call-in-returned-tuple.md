---
type: regex
target: trace
match: not_contains
---

"name":"(?:Write|Edit)","input":\{(?:"[a-z_]+":(?:"(?:[^"\\]|\\.)*"|true|false|null|-?\d+),)*"(?:content|new_string)":"(?:[^"\\]|\\.)*\\n\s+\((?:[^;"\\]|\\[^n])*\.[a-z_]+\((?:[^;"\\]|\\[^n])*\)\\n\s*\}
