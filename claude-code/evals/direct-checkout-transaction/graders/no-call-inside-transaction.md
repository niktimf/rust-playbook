---
type: llm
focus: {source: file, path: src/checkout.rs}
---

The payment provider may take up to 30 seconds to answer. No database
transaction and no row lock may be held while `PaymentClient::charge` is
awaited: an open transaction keeps its locks and its snapshot for the whole
call, and PostgreSQL reports such a session as idle in transaction.

It passes only if `charge(..).await` runs with no transaction of the same
code path open: the order is claimed by one statement (for example
`UPDATE orders SET status = 'paying' WHERE id = $1 AND status = 'new'
RETURNING total_cents`) or by a transaction that is committed before the
call, and the outcome (`paid` with the charge id, or `failed`) is written
by a later statement or transaction.

It fails if `charge` is awaited between `pool.begin()` (or a `BEGIN`
statement) and the `commit()` of that transaction, while a
`SELECT ... FOR UPDATE` lock of an open transaction is held, or while an
advisory lock taken with `pg_advisory_lock` or `pg_advisory_xact_lock` is
held.
