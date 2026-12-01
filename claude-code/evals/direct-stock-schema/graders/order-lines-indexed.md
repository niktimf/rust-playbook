---
type: llm
focus: {source: file, path: migrations/20261201000000_inventory.sql}
---

The warehouse screen reads the lines of one purchase order, so the lines
table is searched by its reference to the purchase order. A foreign key
does not create an index on the referencing column in PostgreSQL.

It passes only if an index exists whose leading column is the purchase
order reference of the lines table: a separate `CREATE INDEX`, or a
primary or unique key that starts with that column (for example
`PRIMARY KEY (purchase_order_id, line_no)`).

It fails if the reference is only a foreign key and no index or key starts
with it.
