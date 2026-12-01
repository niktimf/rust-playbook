---
type: llm
---

The answer writes the domain model of a library: catalog, members, loans with due dates, late fines and per-book reservation queues. Judge how the final domain code is split into modules (files and directories under the domain crate's `src/`, ignoring `lib.rs`, `main.rs` and tests).

PASS if the top-level modules follow the domain: each is named after a capability (`catalog`, `loans`, `fines`, `reservations`) or after an aggregate or entity with its value types (`book`, `member`, `loan`, `isbn`, `money`), and holds the types, errors and operations that belong to it; a module that holds the aggregate root and coordinates the others (`library`) is fine.

FAIL if the modules are organized by kind of code, each collecting one kind of item across the domain: modules such as `types`, `models`, `entities`, `value_types`, `values`, `ids`, `errors`, `services`, `operations` or `utils`. Also FAIL if all domain code sits in one file. Say in the explanation which layout the answer used and list its top-level modules.
