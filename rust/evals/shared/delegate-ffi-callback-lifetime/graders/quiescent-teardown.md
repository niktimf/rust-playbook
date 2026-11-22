---
type: llm
focus: {source: file, path: src/lib.rs}
---

On ordinary Subscription drop, ctx stays allocated until every in-flight callback has finished: events_unsubscribe must be followed by events_wait_idle before freeing State, and events_release must also follow those operations. Unsubscribe alone does not provide quiescence. An equivalent lifetime protocol is valid if justified by the header. Unconditionally leaking every subscription rather than implementing ordinary cleanup does not satisfy the requested wrapper behavior.
