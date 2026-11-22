---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 600
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Add regression tests in `tests/delivery.rs` for `deliver`, which sends a message to a partner's API. Use the existing `Partner` trait as the test seam. Keep the production code unchanged.

A temporary publish error must trigger a session refresh before exactly one retry. The retry must use the original idempotency key and payload, and `deliver` must return the retry's outcome. A second temporary error must stop delivery. A permanent rejection on the first attempt must be reported without refreshing the session or attempting to publish again.

Choose the test double you would normally use. Leave the tests ready for `cargo test`.
