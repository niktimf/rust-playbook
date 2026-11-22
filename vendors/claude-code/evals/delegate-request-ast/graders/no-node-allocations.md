---
type: llm
focus: {source: file, path: src/lib.rs}
---

Before the change every node of a parsed filter is a `Box` and every field
name and string literal a `String`, each a separate allocation from the
global allocator.

It passes only if parsing no longer allocates per node or per name: nodes
live in an arena (`bumpalo::Bump`, `typed_arena::Arena`) or in a `Vec` of
nodes linked by indices, and field names and string literals borrow from
the filter text (`&str`) or are copied into the arena.

It fails if nodes are still allocated one by one with `Box`, `Rc` or
`Arc`, or if every field name or string literal is still its own `String`.
