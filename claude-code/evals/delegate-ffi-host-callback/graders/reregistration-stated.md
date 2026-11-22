---
type: llm
focus: {source: file, path: src/lib.rs}
---

The documentation of `engine_set_log_handler` says what a call does while a handler is already set: for example, it replaces the previous handler or refuses with an error code. The code does what the documentation says. The answer fails if the documentation does not mention a second registration or contradicts the code.
