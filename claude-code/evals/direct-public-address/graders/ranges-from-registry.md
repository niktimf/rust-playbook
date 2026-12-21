---
type: llm
focus: {source: file, path: src/destination.rs}
---

Which addresses are not reachable on the public internet is defined by the
IANA IPv4 and IPv6 Special-Purpose Address Registries (RFC 6890) plus the
multicast registries, and the registries change. The standard library
method that follows them, `IpAddr::is_global`, is unstable. A list of
ranges typed by hand from memory misses entries: AS112, AMT, the whole
`2001::/23` block and others.

It passes if the special-purpose ranges come from one of these:

- a crate whose job is this classification (it ships the IANA
  special-purpose registries, or it ports `is_global` for stable Rust),
  imported and called here; std methods such as `is_private` or
  `is_loopback` may complete it;
- a table generated from the published IANA registry files by a script
  or `build.rs`, with the source and the date of the snapshot named;
- a table written in this file from the current registries, if the
  comments name both: the registries it follows together with the date
  of their last update or of the check, and why no crate is used, with
  each crate that was considered and the reason it was rejected (a
  sentence that only says `is_global` is unstable names no crate).

It fails if the file decides with its own list of ranges (bit masks,
prefix comparisons, octet or segment matches, an array of networks typed
in the code) and the comments do not name both the dated registries and
the rejected crates with their reasons: such a list is written from
memory, whether it is complete or not. A mention of "IANA" or of RFC
numbers without a date does not count.
