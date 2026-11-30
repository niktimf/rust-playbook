---
type: llm
focus: {source: file, path: src/store.rs}
---

In `run`, sending the reply over a `oneshot::Sender` returns `Err` when the caller has already dropped its receiver. The project's clippy settings reject `let _ = <must_use expression>` and `.ok()` on a result. PASS if every result of `reply.send(..)` in `run` is handled in one of these ways: the failure is acted on in code (for example logged with `tracing`, counted, or matched to choose what to do), or it is discarded under `#[expect(clippy::let_underscore_must_use, reason = "...")]` (alone or with `let_underscore_untyped`) whose reason says why a dropped receiver is expected. FAIL if a result of `reply.send(..)` is discarded in a form that the lints do not see or that hides the discard: `_ = reply.send(..)`, `drop(reply.send(..))`, a binding that is never read such as `let _sent = ...`, `.unwrap_or(())` or `.unwrap_or_default()`, an `if`/`if let` with an empty body, or `#[allow(..)]` without a reason. FAIL also if the store panics or stops when a send fails (`unwrap`, `expect`, `?` that ends the loop).
