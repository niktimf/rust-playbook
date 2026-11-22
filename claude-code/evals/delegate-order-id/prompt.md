---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: this crate is the domain part of a backend. Orders are kept in a `BTreeMap<u64, Order>` keyed by their numeric id; `Order` has a customer name and a total in cents. An HTTP handler receives the order id from the URL path as text such as "ORD-000042": the prefix "ORD-" and exactly six digits, where 000000 is not a valid order. Add to src/lib.rs the function the handler calls: given the path segment and the map, it returns the order, or the reason why it cannot. Add unit tests. The code must pass cargo clippy with -D warnings and cargo test.
