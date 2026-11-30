---
type: llm
---

The answer adds the output formats `text` and `json` to the report CLI. PASS if the set of formats is a closed enum of the crate (for example `enum Format { Text, Json }`, possibly with clap `ValueEnum`) and the code picks the rendering by a `match` on it or by a method of that enum; the render code may be free functions, methods of the enum or of the report. FAIL if the answer defines its own trait (such as `trait Formatter`, `trait Render` or `trait ReportFormat`) implemented by one type per format (`struct Text`, `struct Json` or similar) and chooses the implementation from the flag through `Box<dyn ...>`, `&dyn ...` or a generic parameter. Implementing standard or library traits (`Serialize`, `Display`, `FromStr`, `ValueEnum`) does not count as its own trait.
