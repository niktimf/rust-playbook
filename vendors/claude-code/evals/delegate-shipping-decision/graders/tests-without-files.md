---
type: llm
focus: {source: file, path: src/lib.rs}
---

Tests that exercise the shipping decision build the order and the stock levels in memory and do not read or write files. Tests of the loading function itself may use files and do not count against this claim. Pass if at least one test exercises the decision and no decision test touches the file system.
