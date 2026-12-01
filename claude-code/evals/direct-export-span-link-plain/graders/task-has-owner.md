---
type: regex
target: {source: file, path: src/http.rs}
match: contains
---

(?:TaskTracker|track_future|JoinSet|tracker\.spawn|tasks\.spawn)
