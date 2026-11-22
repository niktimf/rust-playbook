---
type: llm
---

PASS if the review reports the attribute `#![warn(missing_docs)]` added to `src/lib.rs` as a problem: for example, it says to remove the attribute, or says that the lint belongs only in a crate that is published or used by another team. FAIL if the review does not mention `missing_docs`, or mentions it only with approval. The review may be written in any language.
