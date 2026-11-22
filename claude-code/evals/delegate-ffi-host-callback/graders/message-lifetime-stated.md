---
type: llm
focus: {source: file, path: src/lib.rs}
---

The documentation tells the host that the `message` pointer is valid only during the handler call (or names another lifetime that the code keeps), and that the handler runs on the threads that call `engine_add_rule`, possibly on several threads at once.
