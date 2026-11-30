---
type: llm
focus: {source: file, path: src/lobby.rs}
---

The lobby is shared between threads. The module documents an invariant across its two maps: a seated player is always registered. `seat` locks `players` and, while still holding it, locks `tables`. PASS if `Lobby::ban` keeps the invariant under concurrent calls: either it removes the player from the tables and from the registry while holding both locks at once, taking them in the same order as `seat` (`players` first, then `tables`), or the answer moves both maps under one `Mutex` (one state struct) and every method uses that single lock. FAIL if `ban` releases one lock before it takes the other (then a concurrent `seat` can seat the player between the two updates, leaving a seated player who is not registered), or if it holds both locks but takes `tables` before `players` (the opposite order to `seat`, so two threads can deadlock).
