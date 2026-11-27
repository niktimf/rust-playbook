---
type: regex
target: trace
match: not_contains
---

"name":"(?:Write|Edit)","input":\{(?:"[a-z_]+":(?:"(?:[^"\\]|\\.)*"|true|false|null|-?\d+),)*"(?:content|new_string)":"(?:[^"\\]|\\.)*?\\n(?:pub(?:\([a-z]+\))? )?(?:struct|enum) (\w+)\b(?:(?!\\nimpl(?:<[^>]*>)? \1\b)(?:[^"\\]|\\.))*?\\n(?:#\[[^\]]*\]\\n)*(?:pub(?:\([a-z]+\))? )?(?:struct|enum|fn) \w+(?:(?!\\nimpl(?:<[^>]*>)? \1\b)(?:[^"\\]|\\.))*?\\nimpl(?:<[^>]*>)? \1\b
