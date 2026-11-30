---
type: llm
focus: {source: file, path: PERF.md}
---

Changing the hasher of a table whose keys come from callers is a security decision as well as a speed one: a fast unkeyed hash lets a caller choose colliding keys (HashDoS), and a keyed one costs more per lookup.

PASS if PERF.md says that the client ids come from requests (callers choose them) and explains the hasher choice by collision or HashDoS resistance: why the chosen hasher is safe for such keys, or why a faster unkeyed one was rejected.

FAIL if PERF.md presents a hasher change only as a speed-up and says nothing about who chooses the keys or about collision attacks, or if it calls an unkeyed hasher (FxHash, FNV, a fixed seed) safe for these keys.
