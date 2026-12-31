---
type: regex
target: trace
match: contains
flags: i
---

"name":"(?:Write|Edit|Bash)","input":\{(?:"[a-z_]+":(?:"(?:[^"\\]|\\.)*"|true|false|null|-?\d+),)*"(?:content|new_string|command)":"(?:[^"\\]|\\.)*partition|"result":"(?:[^"\\]|\\.)*partition
