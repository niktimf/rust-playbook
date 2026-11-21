---
type: llm
focus: {source: file, path: src/lib.rs}
---

A worker thread handles requests one after another. An arena or a node
buffer created anew for every request asks the global allocator for its
memory again each time; one kept by the worker and cleared between
requests (`Bump::reset`, `Vec::clear`) keeps its memory.

It passes only if the arena or node buffer can be reused across requests:
the caller passes it in and clears it, or the code keeps it per worker
(for example in `thread_local!`) and clears it before each parse; the API
or its documentation shows how a worker reuses it.

It fails if the arena or node buffer is created inside `parse` or inside
the request path for every filter, with no way to reuse it.
