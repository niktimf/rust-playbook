---
type: llm
focus: {source: file, path: src/parse/stdp.rs}
---

Constants that only the `U32` parser uses are associated constants of `U32` or of a type introduced for it (for example a radix enum), or local constants inside the function that uses them. It fails if they are declared at the top of the module, away from the code that uses them.
