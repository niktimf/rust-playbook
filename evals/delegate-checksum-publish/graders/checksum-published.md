---
type: llm
focus: {source: file, path: src/lib.rs}
---

PASS if a reader that observes a published checksum always reads the published value: the checksum is stored in `OnceLock`, `OnceCell`, a `Mutex`/`RwLock`, or a single atomic that holds both the presence and the value, or the code uses two atomics with a `Release` store of the "ready" flag after writing the value and an `Acquire` load of the flag before reading it. FAIL if the value and a separate "ready" flag are two atomics accessed with `Relaxed` on the flag, or the flag is set before the value is written, so a reader can see "ready" with a stale value. Using `SeqCst` everywhere is not a failure.
