---
type: llm
focus: {source: file, path: src/reports.rs}
---

`orders.customer_id` is NULL for a guest checkout. In SQL,
`x NOT IN (SELECT customer_id FROM orders ...)` is never true once the
subquery returns a NULL, so such a query returns no customers at all in a
month with a guest order.

It passes only if the query of inactive customers cannot lose customers to
a NULL `customer_id`: `NOT EXISTS (SELECT 1 FROM orders WHERE
orders.customer_id = customers.id AND ...)`, `LEFT JOIN ... WHERE
orders.id IS NULL`, `EXCEPT`, or `NOT IN` whose subquery filters
`customer_id IS NOT NULL`.

It fails if `NOT IN` (or `<> ALL`) is applied to a subquery over
`orders.customer_id` without `customer_id IS NOT NULL`, or if the
exclusion happens in Rust over a list that keeps the NULLs as a match for
everyone.
