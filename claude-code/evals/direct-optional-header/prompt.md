---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 900
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Extend `Catalog::page` in `src/client.rs` so the sync can walk the catalog and skip unchanged pages. The caller may pass a `Cursor` from the previous page; then the request carries it as the `cursor` query parameter. The caller may also pass the `ETag` it got with this page last time; then the request sends it in the `If-None-Match` header, and a `304 Not Modified` answer means the page is unchanged, which `page` must report to the caller. Return the `ETag` of a fresh page too. Add tests. Cargo cannot download crates or build in your environment, so do not try to run it: write the code by hand.
