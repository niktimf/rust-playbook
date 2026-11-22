---
type: llm
focus: {source: file, path: src/lib.rs}
---

Outside `#[cfg(test)]` code, collections and results are built with iterators (`map`, `filter`, `collect`, `collect::<Result<_, _>>()`, `fold`, `try_fold`), not with a `let mut` accumulator filled by a `for` or `while` loop through `push`, `insert`, `extend` or reassignment. A `for` loop whose body only performs a side effect, or contains `.await`, does not count against this claim. A `let mut` iterator advanced with `next()` does not count either.
