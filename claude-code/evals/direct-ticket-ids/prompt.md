---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 900
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Add `Desk::open(&self, subject: &str)` in `src/desk.rs`: it gives the ticket the next id from `next_id`, stores the ticket and returns its id. Worker threads call `open` on the same desk at the same time. An id must never be issued twice during the life of a desk: the ticket store and the mail gateway use it as a key. When the ids run out, `open` fails with an error, and the tickets already opened stay readable. In `src/main.rs`, open a ticket for each subject given on the command line and print the list. Add tests. Cargo cannot download crates or build in your environment, so do not try to run it: write the code by hand.
