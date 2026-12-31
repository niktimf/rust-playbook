---
runs: 3
model: sonnet
max_turns: 50
timeout_seconds: 2700
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

This directory is empty. Create a new Rust command-line tool here named `linecount`. It takes one or more file paths and prints the number of lines of each file and a total at the end. The option `--max-bytes <N>` makes it refuse files larger than N bytes; without the option the limit is 1048576. A file that cannot be read must not stop the others: its error is reported and the exit code is non-zero. Keep the entry point in src/main.rs. Cargo cannot download crates or build in your environment, so do not try to build: write Cargo.toml and the code by hand, and declare in Cargo.toml the dependencies you would normally use. Add unit tests. I am away until the tool is ready and approve the design in advance: decide open questions yourself and write the code in this session.
