---
type: regex
target: {source: file, path: src/meter.rs}
match: not_contains
---

ensure_running|ensure_started|is_running|NotRunning|NotStarted|AlreadyRunning|running\s*:\s*(?:bool|Cell<bool>|AtomicBool)
