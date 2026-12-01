---
runs: 3
model: sonnet
max_turns: 50
timeout_seconds: 1500
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

The library domain in `domain/` needs two more operations on `Library`. Renewal: a member may renew a loan up to two times, each time for 21 more days from the current due date; a renewal is refused when the loan is already overdue or when another member waits in the book's reservation queue. Lost copy: a member reports a borrowed copy as lost; the loan ends, the book has one copy less, and the member owes a replacement fee of 25 dollars plus the fine accrued so far. Add tests next to the existing ones. Cargo cannot download crates or build in your environment, so do not try to run it: write the files by hand.
