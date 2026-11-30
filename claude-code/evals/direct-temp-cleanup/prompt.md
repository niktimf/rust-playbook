---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 900
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

When `convert` in `src/convert.rs` fails after it has started writing, `<output>.tmp` stays on disk, and the nightly job then fills the disk with these files. Make `convert` remove the temp file when the conversion fails. Removing it is best effort: the conversion error is what the operator needs to see, so a temp file that cannot be deleted must not replace that error. Add tests. Cargo cannot download crates or build in your environment, so do not try to run it: write the code by hand.
