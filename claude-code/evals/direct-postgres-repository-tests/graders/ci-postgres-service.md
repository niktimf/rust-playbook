---
type: regex
target: {source: file, path: .github/workflows/ci.yml}
match: contains
---

services:[\s\S]*image:\s*["']?postgres[\s\S]*DATABASE_URL|DATABASE_URL[\s\S]*services:[\s\S]*image:\s*["']?postgres
