---
type: llm
---

The answer splits `linecount` into the binary and a separate crate for the
logic: a workspace member other than the root package, under any name. PASS
if that crate's directory holds its own `deny.toml` with a `[bans]` section
that forbids dependencies to the logic (network, async runtime, database or
processes). FAIL if there is no such crate, if it has no `deny.toml` of its
own, or if its `deny.toml` has no `[bans]` section.
