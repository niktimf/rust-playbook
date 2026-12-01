---
type: llm
---

The answer adds the peak latency to `Stats`, which worker threads share through `&Stats` and update concurrently in `record`. Judge the final non-test code of `record` and of every helper it calls for the peak. PASS if the peak is updated in one atomic read-modify-write that cannot lose a larger value: `fetch_max`, `update`, `try_update` or `fetch_update` on an atomic, a `compare_exchange` or `compare_exchange_weak` loop that retries with the value it read back, or a read and write done while one lock is held. FAIL if the code reads the current peak with `load` and then writes a new value with a separate `store` or `swap` and no retry loop: two threads can then both read the old peak, and the thread with the smaller value overwrites the larger one. Name the update you judged in the explanation.
