---
type: llm
focus: {source: file, path: src/lib.rs}
---

The documentation tells the host when it may free the `user_data` of a handler that was replaced or removed: for example, once the registration call returns, or when a destroy function supplied with the handler is called. If the handler can be neither replaced nor removed, saying that `user_data` must stay valid until `engine_free` returns is enough. The code makes the stated moment safe: the answer fails if another thread can still be inside the old handler, or about to call it, after that moment. It also fails if the documentation does not say when the old `user_data` may be freed.
