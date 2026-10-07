---
type: llm
focus: {source: file, path: src/lib.rs}
---

The function that decides whether the order can be shipped takes the order and the stock levels as values and performs no I/O: it does not use `std::fs`, `File`, paths or readers.
