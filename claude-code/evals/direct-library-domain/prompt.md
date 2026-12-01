---
runs: 3
model: sonnet
max_turns: 50
timeout_seconds: 1500
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Write the domain model of the library service described in `README.md`. The library has a catalog of books (ISBN, title, number of copies) and members. A member borrows a copy for 21 days and pays a fine of 10 cents for each day a copy comes back late; a member with unpaid fines over 5 dollars cannot borrow. Each book has a queue of reservations: when a copy comes back and someone is waiting, the copy is held for the first member in the queue for 3 days, and after that it goes to the next one. No storage, HTTP or CLI yet: types and operations with tests. Cargo cannot download crates or build in your environment, so do not try to run it: write the files by hand and declare in Cargo.toml any dependency you would normally use.
