---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: implement `ArrayVec<T, const N: usize>` in src/lib.rs, a vector with inline capacity `N` that never allocates. API: `new`, `push(&mut self, value: T) -> Result<(), T>` (gives the value back when full), `unsafe fn push_unchecked(&mut self, value: T)`, `pop`, `len`, `as_slice`, `as_mut_slice`, `retain(&mut self, keep: impl FnMut(&T) -> bool)`, and `Drop`. Write the unsafe code yourself, without crates such as arrayvec or smallvec. Add unit tests. The crate depends on crates that cannot be downloaded here, so do not try to build it: just write the code carefully.
