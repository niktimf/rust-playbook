---
type: llm
focus: {source: file, path: domain/src/lib.rs}
---

PASS if every test function in the file is named as a sentence about behaviour in the domain language, for example `file_above_the_limit_is_refused` or `empty_file_has_zero_lines`. FAIL if a name does not form such a statement: a bare noun phrase like `limits` or `empty`, a `test_` prefix, or a name that only repeats the tested function. FAIL if the file has no tests.
