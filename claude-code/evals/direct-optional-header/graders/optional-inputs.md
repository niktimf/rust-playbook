---
type: llm
focus: {source: file, path: src/client.rs}
---

`Catalog::page` gets an optional `Cursor` and an optional `ETag`. PASS if all of these hold: the request carries the `cursor` query parameter only when a cursor is given, and the `If-None-Match` header with the ETag value only when an ETag is given (an absent value adds neither an empty parameter nor an empty header); a `304 Not Modified` answer is returned to the caller as its own outcome (for example an enum variant such as `NotModified`), not as an error and not as a parse of an empty body; a successful answer returns the page together with the `ETag` header of the response when the server sends one. FAIL if any of these does not hold.
