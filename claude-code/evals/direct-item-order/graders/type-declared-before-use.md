---
type: regex
target: trace
match: not_contains
---

"name":"(?:Write|Edit)","input":\{(?:"[a-z_]+":(?:"(?:[^"\\]|\\.)*"|true|false|null|-?\d+),)*"(?:content|new_string)":"(?:[^"\\]|\\.)*?(?:type Error = |type Err = |Result<[^;{"]*?, )([A-Z]\w*)\b(?:[^"\\]|\\.)*?\\n(?:pub(?:\([a-z]+\))? )?(?:enum|struct) \1\b
