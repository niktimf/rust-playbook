---
type: regex
target: trace
match: not_contains
---

"name":"(?:Write|Edit)","input":\{(?:"[a-z_]+":(?:"(?:[^"\\]|\\.)*"|true|false|null|-?\d+),)*"(?:content|new_string)":"(?:[^"\\]|\\.)*\b(?:Ok|Some)\((?:[^;"\\]|\\[^n])*?(?:\?[,).]|\.(?!(?:unwrap|expect)\()[a-z_]+\()
