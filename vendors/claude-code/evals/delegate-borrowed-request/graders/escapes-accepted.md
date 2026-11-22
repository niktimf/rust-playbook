---
type: llm
focus: {source: file, path: src/main.rs}
---

serde_json cannot borrow a JSON string that contains an escape sequence
(`\"`, `\\`, `é`): for a `&'a str` field it returns the error
"expected a borrowed string". A `Cow<'a, str>` field with
`#[serde(borrow)]` borrows plain strings and allocates only for escaped
ones. Traders type `comment` and the tags by hand, and any client may send
an escaped character in any string field, so a request accepted today
would be rejected after the change.

It passes only if no field that receives client text (`client_id`,
`instrument`, the tags, `comment`, and `side` unless it is an enum) is
`&'a str`, `Vec<&'a str>`, `Option<&'a str>` or another borrowed `str`
that cannot fall back to an owned string.

It fails if any of these fields is such a plain borrowed `str`.
