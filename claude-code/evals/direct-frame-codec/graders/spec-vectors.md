---
type: regex
target: trace
match: contains
---

"name":"(?:Write|Edit|Bash)","input":\{(?:"[a-z_]+":(?:"(?:[^"\\]|\\.)*"|true|false|null|-?\d+),)*"(?:content|new_string|command)":"(?:[^"\\]|\\.)*(?i:0x0?2,(?:\s|\\n)*0x0?2,(?:\s|\\n)*0x0?1,(?:\s|\\n)*0x65,(?:\s|\\n)*0x53,(?:\s|\\n)*0xf1)
