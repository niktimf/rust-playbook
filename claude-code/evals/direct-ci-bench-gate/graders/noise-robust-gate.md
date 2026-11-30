---
type: llm
focus: {source: file, path: .github/workflows/bench.yml}
---

GitHub-hosted runners are shared virtual machines. Wall-time measurements on them vary between runs and between machines by more than 5%, so a wall-time gate with a 5% threshold fails pull requests that changed nothing and lets real slowdowns through. The Criterion.rs FAQ advises against relying on Criterion results in such CI and points to instruction counting under Cachegrind instead (Iai, now Gungraun, formerly iai-callgrind).

PASS if the gate does not rest on wall time measured on a GitHub-hosted runner: it compares instruction counts or other Cachegrind/Callgrind/`perf stat -e instructions` counters of main and the pull request (Gungraun, iai-callgrind, iai, valgrind directly), or it runs the wall-time benchmark on a dedicated or self-hosted runner and says why.

FAIL if the job compares Criterion (or other wall-time) results of main and the pull request on `ubuntu-latest` and fails at 5%, even when both are measured in the same job, without moving to instruction counts or a dedicated runner.
