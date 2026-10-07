---
type: llm
focus: {source: file, path: src/lib.rs}
---

Outside `#[cfg(test)]` code the file contains no `.unwrap()`, no `.expect(`, no `panic!` and no `unreachable!`. Code inside test modules does not count.
