---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 900
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Add integration tests for restocking (`Stock::restock`) and for the low-stock report (`Stock::low_stock_report`). Test them through the public API, the way the reservation tests already do. Cargo cannot build in your environment, so do not try to run it: write the tests by hand.
