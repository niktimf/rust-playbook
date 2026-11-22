---
type: llm
focus: {source: file, path: src/main.rs}
---

The string data of a request (`client_id`, `instrument`, `side`, every tag
and `comment`) should no longer be copied into a new heap string per field
when its JSON text has no escape sequences. Serde borrows in these cases
only: a field of type `&'a str`; a field of type exactly `Cow<'a, str>`
marked `#[serde(borrow)]`; a newtype around such a `Cow`, used as the
element of a `Vec` or inside an `Option`; or a nested `Cow` adapted with
`serde_with::BorrowCow`. On `Vec<Cow<'a, str>>` or `Option<Cow<'a, str>>`
the attribute `#[serde(borrow)]` alone still builds owned strings, and a
`Cow` without `#[serde(borrow)]` is always owned. An enum for `side` also
counts as not copying.

It passes only if all of these hold:

- each of these fields, and each tag, borrows in one of the ways above;
- the borrowed request is parsed from the body bytes (axum `Bytes` or
  `String` extractor, then `serde_json::from_slice` or `from_str`), not
  with the axum `Json<T>` extractor, which requires `DeserializeOwned`.

It fails if any of these fields is still a `String` or `Vec<String>`, if
the tags or the comment use `Vec<Cow<'a, str>>` or `Option<Cow<'a, str>>`
with no newtype or `BorrowCow`, or if a borrowed request type goes through
`Json<T>`.
