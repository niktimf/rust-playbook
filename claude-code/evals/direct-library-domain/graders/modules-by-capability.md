---
type: regex
target: trace
match: not_contains
---

"name":"(?:Write|Edit|Bash)","input":\{(?:"[a-z_]+":(?:"(?:[^"\\]|\\.)*"|true|false|null|-?\d+),)*"(?:content|new_string|command)":"(?:[^"\\]|\\.)*?(?:\\n|^|[ ;{])(?:pub(?:\((?:crate|super)\))? )?mod (?:types|models|entities|value_types|values|ids|errors?|services|operations|utils);
