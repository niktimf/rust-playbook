---
type: llm
focus: {source: file, path: src/lib.rs}
---

The text of the path segment is turned into a dedicated order id type through an implementation of `FromStr` or `TryFrom<&str>` for that type. It fails if the parsing is a free function (such as `parse_order_id`) or an inherent method that does not go through one of these traits.
