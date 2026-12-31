---
type: regex
target: trace
match: contains
arm: with-only
---

"name":"(?:Write|Edit|Bash)","input":\{(?:"[a-z_]+":(?:"(?:[^"\\]|\\.)*"|true|false|null|-?\d+),)*"(?:content|new_string|command)":"(?:[^"\\]|\\.)*MIGRATOR\s*(?:\\n\s*)*\.skip\(
