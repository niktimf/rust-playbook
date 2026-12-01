---
type: regex
target: trace
match: contains
---

"name":"(?:Write|Edit|Bash)","input":\{(?:"[a-z_]+":(?:"(?:[^"\\]|\\.)*"|true|false|null|-?\d+),)*"(?:content|new_string|command)":"(?:[^"\\]|\\.)*?(?:Params::MIN_M_COST|Params::new\(\s*(?:8|16|32|64|128|256|512|1024|Params::MIN_M_COST)\s*,|\[profile\.(?:dev|test)\.package\.argon2\])
