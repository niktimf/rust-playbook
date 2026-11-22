---
type: llm
focus: {source: file, path: src/lib.rs}
---

Find the function or method that decides whether the order can be shipped (for example `check`, `can_ship`, `check_order`). Its body, and every function it calls, performs no I/O: no `std::fs`, no `File`, no paths, no readers. A separate function or method that loads the stock file, even on the same type, is allowed and does not count against this claim, as long as the decision does not call it.
