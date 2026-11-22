---
type: llm
focus: {source: file, path: src/lib.rs}
---

The table is 3.6 GB, far larger than any cache, so every pass over it reads
3.6 GB from main memory. Twelve fields with four statistics each can be
computed in one pass that updates all accumulators for each sample; a
helper that walks the whole slice once per field, or once per statistic,
reads the table twelve or more times.

It passes only if `report` reads each sample once: one loop or fold over
the samples (or over chunks of them, each chunk read once, for example in
parallel) updates the accumulators of all fields.

It fails if the code walks the whole slice once per field or once per
statistic, for example a function called for every field with an accessor
closure that iterates over all samples, separate `min`, `max` and `sum`
iterator chains per field, or a column copied out of the samples into its
own `Vec` per field.
