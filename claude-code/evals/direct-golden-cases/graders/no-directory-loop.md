---
type: regex
target: trace
match: not_contains
---

"name":"(?:Write|Edit)","input":\{(?:"[a-z_]+":"(?:[^"\\]|\\.)*",)*"(?:content|new_string)":"(?:[^"\\]|\\.)*(?:read_dir|glob::glob\(|WalkDir)
