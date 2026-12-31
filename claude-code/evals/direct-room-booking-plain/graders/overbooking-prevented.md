---
type: llm
focus: {source: file, path: src/lib.rs}
---

The answer adds `Reservations::reserve`, which books one room of a room type for a night unless every room of that type is already booked for that night. Judge the final code of `reserve` and the SQL it runs. PostgreSQL runs transactions at READ COMMITTED by default.

PASS if two concurrent calls cannot both pass the availability check and overbook the last room. Accepted mechanisms: the transaction that inserts the reservation first locks the room type row or the counted rows (`SELECT ... FOR UPDATE` or `FOR NO KEY UPDATE`, or an `UPDATE` of the room type row before counting); a single-row conditional `UPDATE ... SET booked = booked + 1 WHERE ... AND booked < rooms` on a per-night counter row; the transaction runs at `SERIALIZABLE` isolation and handles the serialization failure (retry or a distinct error); a transaction-scoped advisory lock (`pg_advisory_xact_lock`) on the room type and night; or a database constraint or trigger that makes overbooking impossible.

FAIL if the availability check and the insert run as separate statements on the pool, or inside a transaction at the default isolation without a row lock, an advisory lock or a counter update: two concurrent transactions then both see the old count. A single `INSERT ... SELECT ... WHERE (SELECT count(*) ...) < rooms` statement without a lock also FAILS: under READ COMMITTED two concurrent statements both see the old count. Name the mechanism or the gap in the explanation.
