---
type: regex
target: {source: file, path: src/recorder.rs}
match: not_contains
---

ensure_\w+\s*\(|is_running|is_started|is_stopped|NotRunning|NotStarted|AlreadyStopped|AlreadyStarted|Stopped\s*[,{(]|running\s*:\s*bool|stopped\s*:\s*bool|state\s*:\s*\w*State\b
