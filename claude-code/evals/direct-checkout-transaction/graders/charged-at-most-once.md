---
type: llm
focus: {source: file, path: src/checkout.rs}
---

Two calls of `checkout` for the same order can run at the same time, and
the customer must be charged at most once.

It passes only if at most one of two concurrent calls can reach
`PaymentClient::charge` for an order in status `new`: the transition out of
`new` is a single conditional statement whose affected rows or `RETURNING`
row decide which call proceeds, or the status is read under a row lock and
changed in the same transaction before the lock is released. Passing the
same idempotency key derived from the order to every call of `charge` also
counts, since the provider then charges at most once.

It fails if the code reads the status in one statement and changes it in
another without a lock or a condition on the old status (check, then act),
so that both calls can see `new` and both call `charge` with different
keys.
