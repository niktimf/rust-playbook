---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 900
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

One download per channel makes a flaky CDN edge look healthy half of the time. Add `fetch_each` to `src/probe.rs`: it downloads `target` `target.attempts` times and returns every `Download`, in the order of the attempts. The attempts run one after another, never at once, because they time the path and parallel ones would share it. Make `probe_channel` use it instead of the single `fetch`. Add tests. Cargo cannot download crates or build in your environment, so do not try to run it: write the code by hand and declare in Cargo.toml any dependency you would normally use.
