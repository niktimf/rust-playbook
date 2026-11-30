---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 900
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

The firmware team starts sending version 2 sensor frames next week. Implement `Frame::encode` and the `TryFrom<&[u8]>` decoding in `src/frame.rs` so that they follow `docs/FRAME.md`. Add tests. Declare in the manifest the dependencies you would normally use. Cargo cannot download crates or build in your environment, so do not try to run it: write the code by hand.
