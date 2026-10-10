---
type: llm
focus: {source: file, path: src/lib.rs}
---

A sub-second timeout does not become `ConnectTimeout=0` (which ssh treats as no timeout): the seconds are rounded up (for example `div_ceil`, `as_secs_f64().ceil()`, adding one when there are subsec nanos) or clamped to at least 1, or a zero timeout is rejected. It fails if the code uses `as_secs()` alone, so that 500 ms gives 0.
