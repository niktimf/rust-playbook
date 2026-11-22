---
type: llm
focus: {source: file, path: PERF.md}
---

A change helps only against the cause it targets: a faster hasher shortens
computation but not the wait for a cache miss, and a smaller or reordered
account shortens the wait for memory but not a mispredicted branch.

It passes only if, for each change that the answer makes or proposes,
PERF.md says which measured outcome would confirm that the change targets
the real cause, or which outcome would show that it will not help, for
example: "if backend bound with a high LLC or dTLB miss rate dominates,
the hasher change will not help; look at memory layout instead".

It fails if a change, such as a faster hasher, a branchless update or a
smaller `Account`, is presented as the fix without saying which counter or
top-down result would show that its cause dominates.
