---
type: llm
focus: {source: file, path: src/invoices.rs}
---

The column `amount` is `DOUBLE PRECISION`. SQLx decodes it, and
`SUM(amount)` over it, only into `f64`: `Decimal` and `i64` fail at run
time with "mismatched types".

It passes only if every read is valid: the query casts to the type that
Rust reads (`SUM(amount::numeric)`, `ROUND(...)::bigint`), or a new
migration changes the column to `NUMERIC` or to whole cents, or `f64` is
read and rounded to cents in Rust.

It fails if the float column or its sum is read straight into `Decimal`,
`BigDecimal` or an integer.
