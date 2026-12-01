---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Implement `checkout` in `src/checkout.rs`. An order in status `new` is charged its `total_cents` through `PaymentClient::charge`; when the charge succeeds the order becomes `paid` with the charge id, when the payment is declined it becomes `failed`. The web handler calls `checkout` on every click of the Pay button, and users double-click: two calls for the same order can run at the same time, and the customer must be charged at most once. Cargo cannot download crates or build in your environment, and there is no database, so do not try to run anything: write the files by hand and declare in Cargo.toml any dependency you would normally use.
