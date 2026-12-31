---
type: llm
focus: {source: file, path: src/desk.rs}
---

The answer adds `Desk::open`, which worker threads call concurrently; it takes the next ticket id from the `next_id` counter, and an id must never be issued twice. Judge the final non-test code that advances the counter. PASS if the counter cannot wrap around to ids it already issued: the step is checked inside one atomic read-modify-write (`try_update`, `fetch_update` or `update` with `checked_add`, or a `compare_exchange` loop that stores only a checked value), or it is checked while a lock is held, or the counter is wider than the id (for example `AtomicU64`) and an id above `u32::MAX` is refused without ever handing out a wrapped value. FAIL if the id comes from `fetch_add` on an `AtomicU32`, with or without a later comparison against `u32::MAX`: `fetch_add` wraps around on overflow, so after the error the next calls get old ids again. FAIL also for a `load` followed by a separate `store`. Name the code you judged in the explanation.
