---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 900
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Add `fetch_all_prices` to `src/sync.rs`: it takes the price client and a list of SKUs (there can be thousands) and returns the price of every SKU in the order of the input. At most 8 requests may be in flight at a time, and the first failed request fails the whole call. Add tests. Cargo cannot download crates or build in your environment, so do not try to run it: write the code by hand and declare in Cargo.toml any dependency you would normally use.
