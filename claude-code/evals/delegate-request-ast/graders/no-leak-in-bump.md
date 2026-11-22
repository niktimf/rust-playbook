---
type: llm
focus: {source: file, path: src/lib.rs}
---

`bumpalo::Bump` never runs `Drop` for values allocated in it, neither on
`reset` nor when the arena itself is dropped. A value in the arena that
owns memory from the global allocator, such as a std `String`, `Vec`,
`Box` or `HashMap`, leaks that memory on every request.

It passes if the code does not use `bumpalo`, or if no value allocated in a
`Bump` owns memory from the global allocator: names and literals are
`&str` borrowed from the filter or copied with `alloc_str`, collections are
`bumpalo::collections::Vec` or `String`, or the value is wrapped in
`bumpalo::boxed::Box`, which runs `Drop`.

It fails if a `Bump` holds nodes or values with std `String`, `Vec`, `Box`,
`Rc` or `HashMap` inside, or with `Value::Str(String)` kept from the old
code.
