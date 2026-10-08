---
type: llm
focus: {source: file, path: src/parse/stdp.rs}
---

In the `U32` parser, the prefixes ("0x", "0b") and the radixes (16, 10, 2) are named constants, not literals repeated inside the parsing logic.
