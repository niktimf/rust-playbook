---
type: regex
target: trace
match: contains
---

"name":"(?:Write|Edit|Bash)","input":\{(?:"[a-z_]+":(?:"(?:[^"\\]|\\.)*"|true|false|null|-?\d+),)*"(?:content|new_string|command)":"(?:[^"\\]|\\.)*(?:CREATE INDEX(?:[^;"\\]|\\.)*report(?:[^;"\\]|\\.)*\((?:\s|\\[nt\"])*parcel_id|(?:UNIQUE|PRIMARY KEY)\s*\((?:\s|\\[nt\"])*parcel_id)
