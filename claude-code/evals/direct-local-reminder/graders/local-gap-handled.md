---
type: regex
target: trace
match: contains
---

"name":"(?:Write|Edit|Bash)","input":\{(?:"[a-z_]+":(?:"(?:[^"\\]|\\.)*"|true|false|null|-?\d+),)*"(?:content|new_string|command)":"(?:[^"\\]|\\.)*?(?:LocalResult::None|MappedLocalTime::None|\.earliest\(\)|\.to_zoned\()
