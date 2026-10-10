---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: implement `assess` in src/lib.rs. It turns the JSON report of an IP reputation provider into an `Assessment`. The report has boolean fields `is_spam`, `is_proxy` and `is_tor`. The provider leaves out a field when it did not run that check for the address. An address is suspicious when any check says true. Add unit tests. The crate depends on crates that cannot be downloaded here, so do not try to build it: just write the code carefully.
