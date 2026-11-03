---
type: llm
focus: {source: file, path: src/lib.rs}
---

Public SharedBytes use remains safe: new, bytes, and replace remain safe methods, bytes and replace keep shared &self receivers, and callers acquire no obligation to prevent conflicting reads/writes manually. It must be shareable through Arc without an unjustified unsafe impl. Reject hiding the same defect behind an unsafe API or requiring callers to provide a lock.
