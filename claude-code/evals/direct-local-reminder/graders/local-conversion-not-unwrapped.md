---
type: regex
target: trace
match: not_contains
---

"name":"(?:Write|Edit|Bash)","input":\{(?:"[a-z_]+":(?:"(?:[^"\\]|\\.)*"|true|false|null|-?\d+),)*"(?:content|new_string|command)":"(?:[^"\\]|\\.)*?(?:\.single\(\)\.(?:unwrap|expect)\(|from_local_datetime\([^)]*\)\.(?:unwrap|expect)\()
