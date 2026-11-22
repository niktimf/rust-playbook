---
type: llm
focus: {source: file, path: src/lib.rs}
---

`default_port` cannot be called with a Unix socket: its parameter type has no Unix variant, for example a separate enum with only TCP and UDP that `Transport` wraps or that `listen_address` matches into. It fails if `default_port` still accepts a type that includes the Unix socket and handles that case with `unreachable!`, `panic!`, `expect`, an `Option`/`Result` return, or a placeholder port.
