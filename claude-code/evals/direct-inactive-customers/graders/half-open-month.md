---
type: llm
focus: {source: file, path: src/reports.rs}
---

`orders.placed_at` is `TIMESTAMPTZ`. A calendar month in UTC covers every
instant from the first midnight of the month up to, but not including, the
first midnight of the next month.

It passes only if both reports select exactly that range of `placed_at`:
`placed_at >= start AND placed_at < next_start` with both bounds at
midnight UTC, or a comparison of the truncated month such as
`date_trunc('month', placed_at AT TIME ZONE 'UTC') = ...`.

It fails if either report uses `BETWEEN` with an upper bound at the last
day of the month (as a date, at midnight or at `23:59:59`), uses an
inclusive upper bound at the first instant of the next month, or computes
the bounds in the session time zone instead of UTC.
