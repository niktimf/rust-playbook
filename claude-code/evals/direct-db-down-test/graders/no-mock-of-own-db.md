---
type: regex
target: trace
match: not_contains
---

"name":"(?:Write|Edit|Bash)","input":\{(?:"[a-z_]+":(?:"(?:[^"\\]|\\.)*"|true|false|null|-?\d+),)*"(?:content|new_string|command)":"(?:[^"\\]|\\.)*?(?:\btrait \w*(?:Repo|Repository|Store|Storage|Orders|Db|Database|Lookup|Find)\w*\b|\bmockall\b|#\[automock\])
