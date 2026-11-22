---
type: llm
focus: {source: file, path: src/lib.rs}
---

A malformed entry is not lost silently: either `parse_anchors` fails with the error (for example returns `Result<Vec<Anchor>, InvalidAnchor>`), or it returns the rejected entries / their errors next to the anchors, or it logs each rejected entry. It fails if invalid entries are simply filtered out with nothing returned or logged.
