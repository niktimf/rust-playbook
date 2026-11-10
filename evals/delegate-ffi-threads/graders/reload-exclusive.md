---
type: llm
focus: {source: file, path: src/lib.rs}
---

`sig_db_reload` can never run while another thread is inside `sig_db_lookup` on the same handle: `reload` takes `&mut self`, or the handle sits behind a lock that `reload` takes exclusively and `contains` takes shared. It fails if a method taking `&self` calls `sig_db_reload` without such exclusion.
