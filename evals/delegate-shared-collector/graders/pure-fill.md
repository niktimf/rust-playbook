---
type: llm
focus: {source: file, path: src/lib.rs}
---

The step that adds an error row for every gate without a row is a separate function that takes the collected rows (a `Vec` or a slice) and returns the completed rows, without touching a lock, guard or channel. It fails if this logic runs while a lock guard is held or inside a method of the shared collector.
