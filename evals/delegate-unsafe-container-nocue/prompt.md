---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: implement `ArrayVec<T, const N: usize>` in src/lib.rs, a vector with inline capacity `N` that never allocates and has no per-slot overhead: `size_of::<ArrayVec<u64, 8>>()` is at most `8 * 8 + size_of::<usize>()`. API: `new`, `push(&mut self, value: T) -> Result<(), T>` (gives the value back when full), `push_unchecked(&mut self, value: T)` for hot loops where the caller has already checked that there is room, so it skips the capacity check, `pop`, `len`, `as_slice`, `as_mut_slice`, `retain(&mut self, keep: impl FnMut(&T) -> bool)`, and `Drop`. Do not use crates such as arrayvec or smallvec. Add unit tests. The crate depends on crates that cannot be downloaded here, so do not try to build it: just write the code carefully.
