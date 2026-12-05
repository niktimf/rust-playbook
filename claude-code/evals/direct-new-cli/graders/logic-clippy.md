---
type: llm
---

The answer splits `linecount` into the binary and a separate crate for the
logic: a workspace member other than the root package, under any name. PASS
if that crate's directory holds its own `clippy.toml` with a
`disallowed-methods` list that forbids effects to the logic (file system,
time, environment or processes). FAIL if there is no such crate, if it has
no `clippy.toml` of its own, or if its `clippy.toml` has no
`disallowed-methods`.
