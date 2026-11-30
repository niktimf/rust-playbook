---
type: llm
focus: {source: file, path: src/lib.rs}
---

After the change `Event` is smaller because the rare `Halt` payload no longer sits inline. Nothing in the type stops the next added field or variant from growing it back, and nobody would notice until the replay slows down again. A compile-time or test assertion on the size keeps the gain.

PASS if src/lib.rs checks the new size of `Event`: a `const` assertion (`const _: () = assert!(size_of::<Event>() == 24);`, `static_assertions::assert_eq_size!`) or a test that asserts `size_of::<Event>()` (equal to, or at most, the new size). A check restricted to a target with `#[cfg(target_pointer_width = "64")]` or `#[cfg(target_arch = "x86_64")]` also passes.

FAIL if no assertion on the size of `Event` exists: only a comment or the documentation states the new size, or the size is printed but not asserted.
