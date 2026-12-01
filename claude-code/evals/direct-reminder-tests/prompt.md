---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 900
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

`customers_to_remind` in `src/remind.rs` picks the customers who get the monthly "we miss you" email. It works, but it has no tests, and the marketing team is about to ask for changes to its rules. Add tests for it. Cargo cannot download crates or build in your environment, so do not try to run it: write the code by hand.
