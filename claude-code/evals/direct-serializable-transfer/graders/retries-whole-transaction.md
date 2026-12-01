---
type: llm
focus: {source: file, path: src/transfer.rs}
---

At the `SERIALIZABLE` level PostgreSQL aborts one of two conflicting
concurrent transactions with a serialization failure (SQLSTATE `40001`),
and its documentation says that applications using this level must be
prepared to retry transactions. The retry has to run the whole transaction
again from `BEGIN`: the aborted transaction cannot continue, and its reads
are stale.

It passes only if `transfer` (or a helper it calls) recognises a
serialization failure by SQLSTATE `40001` (`could not serialize access`;
recognising deadlock `40P01` as well also counts) and runs the whole
transaction again, from beginning it through the reads to the commit, with
a bounded number of attempts.

It fails if a serialization failure is returned to the caller without any
retry, if only the failed statement is re-executed inside the aborted
transaction, or if the retry has no bound on the number of attempts.
