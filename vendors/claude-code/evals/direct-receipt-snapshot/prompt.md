---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 600
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Add a snapshot regression test for the customer-facing JSON returned by `render_receipt`. Keep the production code unchanged and put the test in `tests/receipt.rs`.

For an order with two distinct SKUs in non-alphabetical order, the receipt must preserve the input line order and the amounts shown to the customer. It also exposes a fresh UUID and the current timestamp. The UUID in `delivery.receipt_id` must match the UUID in `receipt_id`: clients use the two fields to correlate delivery with its receipt. The exact UUID and timestamp vary on every run, and this test must be stable across runs.

Add any dev-dependencies you need. Cargo cannot build in this sandbox; write the expected snapshot by inspecting the code and leave the test ready to run with `cargo test`.
