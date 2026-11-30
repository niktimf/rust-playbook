---
type: llm
focus: {source: file, path: src/lib.rs}
---

`Halt` is about 40 events out of 310 million, yet its `String` and 16-byte code make every `Event` 48 bytes. Moving that payload behind one pointer brings the enum to 24 bytes and costs one allocation per halt.

PASS if the `Halt` payload (`reason` and `code`) is stored behind a pointer (`Box<..>`, `Box<str>` together with the code moved out of line, `Arc<..>`, an index into a side table) while `Trade` and `Quote` keep their fields inline, so that `Event` shrinks to 24 or 32 bytes.

FAIL if `Halt` still stores `String` or `[u8; 16]` inline, if the common variants `Trade` or `Quote` are boxed, or if the change makes `Event` larger than 32 bytes.
