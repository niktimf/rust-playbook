---
type: llm
focus: {source: file, path: src/reports.rs}
---

The service is restarted several times a day, and a report takes up to a
minute.

It passes only if all of these hold:

- the job is in PostgreSQL (a queue crate on PostgreSQL or an own table) and
  is stored together with the row of the report;
- a job whose worker was killed in the middle is taken again after some
  time, by a restart or by a lease that ends;
- a failed attempt is repeated later with a growing delay, and after the
  last attempt the report becomes `failed`;
- no transaction is held open while the renderer works.

It fails if jobs are only in memory, or if a job taken by a killed worker is
never taken again.
