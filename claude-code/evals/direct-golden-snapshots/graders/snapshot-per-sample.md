---
type: regex
target: trace
match: contains
---

"name":"(?:Write|Edit)","input":\{(?:"[a-z_]+":"(?:[^"\\]|\\.)*",)*"(?:content|new_string)":"(?:[^"\\]|\\.)*(?:glob!\(|#\[files\()
