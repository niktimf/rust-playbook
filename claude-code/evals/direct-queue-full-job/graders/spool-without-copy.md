---
type: llm
focus: {source: file, path: src/lib.rs}
---

`accept` gives a new job to `Dispatcher::submit` and, when the queue is full, writes the job to the spool. PASS if `accept` spools the job that `submit` handed back in its error, and never copies the job: no `job.clone()`, `document.clone()`, `to_vec()` or `to_owned()` of the document to keep a copy for the spool. FAIL if `accept` clones the job or its document before `submit` to keep a copy for the spool, if it writes every job to the spool before trying the queue, or if a job that the full queue rejected is lost.
