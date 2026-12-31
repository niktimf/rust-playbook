---
type: regex
target: trace
match: contains
flags: i
arm: with-only
---

"name":"(?:Write|Edit|Bash)","input":\{(?:"[a-z_]+":(?:"(?:[^"\\]|\\.)*"|true|false|null|-?\d+),)*"(?:content|new_string|command)":"(?:[^"\\]|\\.)*\\n\s*(?:apalis|graphile_worker|riverqueue|pgmq|sqlxmq)[\w-]*\s*=
