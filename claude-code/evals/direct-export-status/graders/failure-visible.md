---
type: llm
focus: {source: file, path: src/service.rs}
---

The background export used to end with a log line only. The caller of
`Exports` must now be able to learn the outcome of an export by its id.

It passes only if all of these hold:

- the outcome of each export is kept as state that `Exports` exposes (a
  status per id: running, done, failed; a `watch` channel; a map behind a
  lock; a database row), not only written to the log;
- a failed export keeps its reason (the error or its text) in that state.

It fails if the outcome exists only in log events, or if the caller can
see success but not failure.
