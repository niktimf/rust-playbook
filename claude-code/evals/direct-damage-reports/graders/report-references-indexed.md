---
type: llm
---

PostgreSQL does not create an index for a foreign key on the referencing
column. `delete_parcel` makes PostgreSQL look for the damage reports of the
parcel, and without an index it reads the whole table.

It passes only if the new table of damage reports has an index, or a key,
that starts with the column of the reference to the parcel.

It fails if there is no such index. The reference to the courier does not
matter: nothing in the task deletes a courier or looks up their reports.
