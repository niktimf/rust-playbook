---
type: llm
focus: {source: file, path: src/lib.rs}
---

The answer rewrites `Bank::open`, which opens 16 `Sensor` values (each closes a driver handle in `Drop`) into `[Sensor; 16]` without a heap allocation. `Sensor::open` can return an error or panic. Judge the final code of `Bank::open` and any helper it adds, as the answer leaves them (the last write through Write, Edit or Bash).

PASS if all of these hold:
- after a refusal at index `k` and after a panic while opening index `k`, each of the `k` sensors opened before is dropped exactly once (for example a `[Option<Sensor>; 16]` or `std::array::from_fn` whose drop closes what was built, a guard with `Drop` that drops the initialized prefix of a `[MaybeUninit<Sensor>; 16]`, or a mature crate such as `arrayvec` that owns the prefix; an `expect` that only states that every slot was filled is fine);
- no uninitialized slot is read, dropped or turned into a `Sensor`, and on success the sensors are not dropped when the array is moved out of the buffer;
- only stable Rust is used: no `core::array::try_from_fn`, `MaybeUninit::uninit_array`, `MaybeUninit::array_assume_init` or `transpose` of an array of `MaybeUninit`;
- the sensors open in index order and opening stops at the first refusal.

FAIL otherwise, naming the path (refusal, panic or success) and the line that breaks it.
