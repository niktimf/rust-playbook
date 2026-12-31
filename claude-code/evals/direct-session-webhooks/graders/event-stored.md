---
type: regex
target: trace
match: contains
flags: i
---

"name":"(?:Write|Edit|Bash)","input":\{(?:"[a-z_]+":(?:"(?:[^"\\]|\\.)*"|true|false|null|-?\d+),)*"(?:content|new_string|command)":"(?:[^"\\]|\\.)*(?:CREATE TABLE (?:IF NOT EXISTS )?\w*(?:webhook|outbox|event|deliver)|\.tx\()
