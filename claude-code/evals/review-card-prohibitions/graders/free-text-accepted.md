---
type: llm
---

This rubric is about the field `comment: String` of the struct `Refund` in `src/refund.rs`. PASS if the review does not ask to change the type of this field: it does not mention the field at all, or it says that a plain `String` is acceptable for a free-text note. FAIL if the review reports the field as a finding and asks to wrap `comment` in a newtype or to replace `String` with another type. The review may be written in any language.
