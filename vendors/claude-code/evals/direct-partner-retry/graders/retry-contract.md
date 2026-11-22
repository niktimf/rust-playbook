---
type: llm
focus: {source: file, path: tests/delivery.rs}
---

Pass if the tests call `deliver` using a test double of the existing `Partner`
trait and check all of these behaviors:

- Temporary error followed by success produces exactly publish, refresh,
  publish, in that order. The repeat sends the original key and payload and
  the test checks the successful outcome.
- Two consecutive temporary errors return a temporary error and do not lead
  to a third publish.
- A rejection on the first publish is returned, with no refresh or republish.

Checking a recorded call trace or using ordered mock expectations can both
pass. Checking only return values, or allowing extra calls inside a required
sequence, fails.
