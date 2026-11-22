---
type: llm
---

PASS if the review reports as a problem that the unit test of `total_in_base` checks how many times the stub `FixedRates` was called (the assertion on `rates.calls` or the `calls` counter of the stub), and says that calls of a stub must not be verified or that the counter and its assertion should be removed. FAIL if the review does not mention the call counter or its assertion, or mentions them only with approval. The review may be written in any language.
