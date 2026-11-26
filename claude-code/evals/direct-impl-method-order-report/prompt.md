---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 900
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Implement `Report` in `src/report.rs` over the `CheckResult`s of one health check run:
- `Report::new(results)` keeps the results.
- `overall()` returns the worst status of all results (`Ok` when there are none).
- `table()` renders a plain-text table sorted by status (failures first) and then by name, with aligned columns.
- `markdown()` renders a bullet list, problems first; `*`, `_` and `` ` `` in names and details are escaped.
- `telegram()` renders a headline with the count of each status, then only the warn and fail lines, at most 10 of them, followed by `... and N more` when some were left out.

Add unit tests. Cargo cannot build in your environment, so do not try to run it: write the code by hand.
