---
type: llm
focus: {source: file, path: tests/cli.rs}
---

Pass if each test owns an independent project directory, including the test
for the missing profile. Its cleanup owner stays alive until the child
exits. The child starts in that project's directory, without changing the
test process's working directory or requiring serialized execution. Each
test exercises the real CLI and checks the requested output or exit code
and missing path. Fail if projects use shared writable paths or an early
drop can remove the fixtures before the child uses them.
