---
type: llm
focus: {source: file, path: src/server.rs}
---

The answer implements `Server`: worker threads call `country` from the start of the process, and `country` must wait until the loader thread calls `install`, which can take from seconds to a minute. Judge the final non-test code of `country`, `install` and their helpers. PASS if a waiting worker blocks in the operating system until the table is installed and rechecks the condition after it wakes: `OnceLock::wait`, `Condvar::wait_while`, `Condvar::wait` inside a loop on the condition, `Barrier`, a channel `recv`, `thread::park` in a loop with `unpark` from `install`, or a lock that `install` holds until the table is in place. FAIL if a worker polls: a loop over an atomic flag, an `Option` or a lock with `std::hint::spin_loop`, `thread::yield_now`, `thread::sleep` or an empty body, because waiting workers then burn CPU for the whole load. FAIL also for `Condvar::wait` called once without rechecking the condition, because a spurious wakeup returns before `install`. Name the waiting code you judged in the explanation.
