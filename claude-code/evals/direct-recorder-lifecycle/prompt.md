---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 900
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Implement the recorder in `src/recorder.rs`. `start` creates the output file at a given path, `record` appends one sample per line using the `Display` of `Sample`, and `stop` flushes the file and returns how many samples were written. Samples can only be recorded while the recorder is running, and a stopped recorder is never started again. Add unit tests. Cargo cannot build in your environment, so do not try to run it: write the code by hand.
