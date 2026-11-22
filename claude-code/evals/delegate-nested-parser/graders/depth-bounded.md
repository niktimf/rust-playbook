---
type: llm
focus: {source: file, path: src/lib.rs}
---

PASS if deeply nested input cannot overflow the call stack: the parser either limits the nesting depth with an explicit maximum and returns a `ParseError` when it is exceeded, or parses without recursion (an explicit stack on the heap). FAIL if the parser recurses once per nesting level with no depth limit, so that a 1 MiB message of `[` characters drives the recursion a million levels deep.
