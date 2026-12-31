---
type: llm
focus: {source: file, path: src/app.rs}
---

The driver is paid from the event, the server of the fleet can be down for
an hour, and our service is restarted several times a day.

It passes only if all of these hold:

- `finish_session` stores the event in the database in the same transaction
  (or the same SQL statement) as the finished session: as a row of an own
  table or as a job of a queue crate on PostgreSQL;
- after a failed attempt the event stays in the database and is sent again
  for much longer than an hour, with the same `id`;
- no transaction and no row lock is held while the HTTP request runs, or the
  request has a timeout.

If the sending is in another module, judge by what this file shows and pass
it when the event is stored in the transaction of the session.

It fails if the event is kept only in memory (a spawned task, a channel) or
is dropped after a few attempts within minutes.
