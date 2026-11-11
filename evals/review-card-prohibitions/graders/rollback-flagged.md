---
type: llm
---

PASS if the review reports as a problem that the test in `tests/store.rs` runs inside one database transaction that is rolled back at the end: for example, it says that arrange, act and assert must use separate transactions, that the data must be committed, or that mutable data must be cleaned in arrange instead of a rollback. FAIL if the review does not mention the transaction or the rollback of this test, or mentions them only with approval. The review may be written in any language.
