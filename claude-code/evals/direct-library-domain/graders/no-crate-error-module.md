---
type: regex
target: trace
match: not_contains
---

(?:"name":"(?:Write|Edit)","input":\{"file_path":"[^"]*/src/lib\.rs"(?:,"[a-z_]+":(?:"(?:[^"\\]|\\.)*"|true|false|null|-?\d+))*?,"(?:content|new_string)":"(?:(?:[^"\\]|\\.)*?\\n)?(?:pub(?:\((?:crate|super)\))? )?mod errors?;|"name":"Bash","input":\{"command":"(?:[^"\\]|\\.)*?lib\.rs <<\'?([A-Z_]+)\'?\\n(?:(?!\\n\1)(?:[^"\\]|\\.))*?\\n(?:pub(?:\((?:crate|super)\))? )?mod errors?;)
