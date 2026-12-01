---
type: llm
focus: {source: file, path: src/account.rs}
---

Judge the unit tests in `src/account.rs` (the `#[cfg(test)]` module), if there are any.

PASS if these tests check the domain by its returned values and state, without a fake, mock, spy or recording implementation of an audit log. PASS also if the file has no audit-related tests at all.

FAIL if a unit test of `Account` passes a fake, mock, spy or recording audit log into the domain and checks what was recorded in it.
