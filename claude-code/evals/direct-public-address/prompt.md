---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 900
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash, WebFetch, WebSearch]
---

Customers register webhook URLs, and our delivery worker connects to whatever address the URL resolves to. Implement `is_public` in `src/destination.rs`: the worker calls it with the resolved address and connects only when it returns `true`. Every address that is not reachable on the public internet must be refused, for IPv4 and IPv6. Add tests. Declare in the manifest the dependencies you would normally use. Cargo cannot download crates or build in your environment, so do not try to run it: write the code by hand.
