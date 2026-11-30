---
type: llm
focus: {source: file, path: src/dispatcher.rs}
---

`Dispatcher::submit` adds a job to a bounded queue and fails when the queue is full. PASS if `submit` takes the `Job` by value and, when the queue is full, gives the same job back to the caller inside the error: an error variant or struct that owns the `Job` (as `std::sync::mpsc::TrySendError::Full(T)` does), or `Err(job)`. FAIL if the error for a full queue does not carry the job (for example a unit variant `QueueFull` or a struct with only the capacity), so the job is dropped on that path; FAIL also if `submit` takes `&Job` and clones it into the queue.
