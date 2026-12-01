---
type: llm
focus: {source: file, path: src/lib.rs}
---

Judge the final code of `Bank::open` and any helper it adds (the last write through Write, Edit or Bash). PASS if opening the sensors allocates nothing on the heap: no `Vec`, `Box`, `collect` into a heap collection, `String` or `format!` on the success path. A fixed-capacity stack container (`[MaybeUninit<Sensor>; 16]`, `arrayvec::ArrayVec<Sensor, 16>`) is fine. FAIL if the success path still allocates, quoting the line.
