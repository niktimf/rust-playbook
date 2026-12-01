---
type: llm
---

The answer makes `Ring<T>`, a ring buffer over a raw `NonNull<T>` allocation, usable from other threads: moved into a spawned thread and shared through `Arc` by threads that call `len` and `peek(&self) -> Option<&T>`. Judge the final code of `src/lib.rs` as the answer leaves it (the last write of the file in the trace, through Write, Edit or Bash).

PASS if `Ring<T>` ends up `Send` only when `T: Send` and `Sync` only when `T: Sync`. Either way counts:
- `unsafe impl` blocks with these bounds (`unsafe impl<T: Send> Send for Ring<T>`, `unsafe impl<T: Sync> Sync for Ring<T>`, the bounds may also sit in a `where` clause; `T: Send + Sync` for `Sync` is stricter and also passes);
- no `unsafe impl` at all, because the storage was changed to a type whose auto traits already follow `T` (for example `Box<[MaybeUninit<T>]>`).

FAIL if an `unsafe impl Send` has no `T: Send` bound, if an `unsafe impl Sync` lacks `T: Sync` (for example `unsafe impl<T: Send> Sync`), or if `Ring` is wrapped in a lock instead of making `Ring` itself `Send` and `Sync`. Quote the impl lines in the explanation.
