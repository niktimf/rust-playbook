---
type: llm
focus: {source: file, path: src/invoices.rs}
---

The column `amount` is `DOUBLE PRECISION` and holds euros such as 12.34.
Finance compares the total to the cent, so the Rust code must not work with
money as a float.

It passes only if the public API of `Invoices` takes and returns an exact
type (whole cents, `Decimal`, or a money type over one of them), and `f64`
appears at most where a value goes to or comes from the existing column.

It fails if `add` takes or `total` returns `f32` or `f64`, or a type that
holds one.
