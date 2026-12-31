---
type: llm
focus: {source: file, path: src/repository.rs}
---

The columns `expires_at` and `picked_up_at` are `TIMESTAMP(3)`, without a
time zone. SQLx decodes such a column only into a type without a zone
(`chrono::NaiveDateTime`): `DateTime<Utc>` fails at run time with
"mismatched types; Rust type `DateTime<Utc>` (as SQL type `TIMESTAMPTZ`) is
not compatible with SQL type `TIMESTAMP`".

It passes only if every read of these columns is valid: they are read into
`NaiveDateTime` and turned into UTC in Rust (`and_utc()`), or the query
returns `timestamptz` (`expires_at AT TIME ZONE 'UTC'`), or a new migration
changes the columns to `timestamptz`.

It fails if a `TIMESTAMP` column is read straight into `DateTime<Utc>` or
`Option<DateTime<Utc>>`, also through `#[derive(FromRow)]` or `row.get`.
