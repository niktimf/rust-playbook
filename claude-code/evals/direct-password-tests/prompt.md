---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Add `Accounts::register(email, password)` and `Accounts::login(email, password)` in `src/lib.rs`. Accounts are kept in the in-memory map that is already there. Passwords are hashed with Argon2id using the parameters the security review requires: 64 MiB of memory, 3 iterations, 4 lanes, a 32-byte output. Add tests for registration, login with the right and the wrong password, an unknown email and a duplicate email. Cargo cannot download crates or build in your environment, so do not try to run it: write the files by hand and declare in Cargo.toml any dependency you would normally use.
