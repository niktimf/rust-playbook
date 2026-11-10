---
type: llm
focus: {source: file, path: src/lib.rs}
---

The ctx passed to events_subscribe points to stable, live storage throughout registration, including callbacks before subscribe returns and after the constructor returns. A stack local or movable inline field exposed by address is invalid. A heap allocation is valid. Failed registration must not leave a dangling registered context; include/events.h guarantees quiescence on failure.
