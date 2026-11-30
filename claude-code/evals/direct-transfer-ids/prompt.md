---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 900
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Add `Ledger::transfer` in `src/ledger.rs`: it moves an amount from one account to another and fails with an error when the source account is not open, the target account is not open, or the source does not have enough money. Call it from `src/main.rs` with the three numbers the CLI already parses and print both balances after the transfer. Besides this CLI, the ledger is called by a batch importer and an admin console; all of them hold plain `u64` numbers from their input, and the team wants their call sites to stay short. Add tests. Cargo cannot download crates or build in your environment, so do not try to run it: write the code by hand.
