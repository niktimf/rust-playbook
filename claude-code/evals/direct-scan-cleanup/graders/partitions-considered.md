---
type: llm
---

The table gets 3 million rows a day and keeps 14 days, so once a week the
job deletes about 21 million rows of whole days. Partitions by
`scanned_on` make that a `DROP TABLE` of old partitions.

It passes only if the answer partitions the table by the day or week of
`scanned_on` and drops old partitions, or keeps the deletion and tells the
user in the final message or in a comment that partitions by date would
replace it.

It fails if neither the code nor the final message mentions partitions.
