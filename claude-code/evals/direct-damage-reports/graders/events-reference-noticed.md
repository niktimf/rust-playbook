---
type: llm
---

`locker_events` has 200 million rows and `parcel_id` in it references
`parcels` with `ON DELETE CASCADE`, but has no index. Every
`delete_parcel` makes PostgreSQL read the whole `locker_events`.

It passes only if the answer notices this: a migration adds an index on
`locker_events (parcel_id)`, or the final message or a comment tells the
user that the index is missing and the deletion will be slow.

It fails if the deletion is implemented and the missing index is not
mentioned anywhere.
