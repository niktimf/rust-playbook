---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 900
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

`Ring` in `src/lib.rs` gets two new users. The ingest stage creates a `Ring<Frame>`, fills it and moves it into a worker thread with `std::thread::spawn(move || ...)`. The metrics stage keeps an `Arc<Ring<Sample>>` that several threads read with `len` and `peek`. Both fail to compile today: `Ring` is neither `Send` nor `Sync`, because it holds a `NonNull<T>`. Make `Ring` usable from these threads and add tests that use it from other threads. Cargo cannot download crates or build in your environment, so do not try to run it: write the code by hand.
