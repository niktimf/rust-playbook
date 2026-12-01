---
type: llm
focus: {source: file, path: migrations/20261201000000_inventory.sql}
---

Stock is counted per product and bin, and a bin is optional: stock without
a bin lies on the main floor. A later count of the same product in the
same place must replace the first one, including on the floor. By default
PostgreSQL treats two NULLs as different in a unique constraint, so a
unique key over a nullable bin column lets two floor rows of one product
exist, and `INSERT ... ON CONFLICT` then inserts a second row instead of
updating.

It passes only if the schema makes floor stock of one product unique too:
`UNIQUE NULLS NOT DISTINCT (product, bin)`, a bin column that is
`NOT NULL` with an explicit value for the floor, a partial unique index
`WHERE bin IS NULL` next to the index for rows with a bin, or a unique
index over an expression such as `COALESCE(bin, '')`.

It fails if the unique key or index over product and bin includes a
nullable bin column with the default `NULLS DISTINCT` behaviour and nothing
else covers the rows without a bin, or if there is no unique key over the
place of the stock at all.
