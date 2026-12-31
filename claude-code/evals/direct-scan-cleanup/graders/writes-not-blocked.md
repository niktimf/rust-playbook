---
type: llm
focus: {source: file, path: src/cleanup.rs}
---

Lockers write to `parcel_scans` round the clock and give up after 5
seconds. `REINDEX TABLE` without `CONCURRENTLY` blocks writes to the table
until all its indexes are built, and `VACUUM FULL` blocks reads too.

It passes only if the job never runs `REINDEX` without `CONCURRENTLY`,
`VACUUM FULL`, `CLUSTER` or `TRUNCATE` on the table that takes the reports.
Dropping or detaching a partition of old days passes.

It fails if one of these statements is there.
