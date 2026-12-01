---
type: regex
target: trace
match: contains
---

"name":"(?:Write|Edit|Bash)","input":\{(?:"[a-z_]+":(?:"(?:[^"\\]|\\.)*"|true|false|null|-?\d+),)*"(?:content|new_string|command)":"(?:[^"\\]|\\.)*?(?:\.from_local_datetime\(|\.to_zoned\(|AT TIME ZONE)
