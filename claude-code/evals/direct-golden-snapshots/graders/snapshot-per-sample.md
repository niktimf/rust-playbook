---
type: regex
target: trace
match: contains
---

"name":"(?:Write|Edit)","input":\{(?:"[a-z_]+":(?:"(?:[^"\\]|\\.)*"|true|false|null|-?\d+),)*"(?:content|new_string)":"(?:[^"\\]|\\.)*(?:glob!\((?:[^"\\]|\\.)*assert_\w*snapshot!|#\[files\((?:[^"\\]|\\.)*assert_\w*snapshot!)
