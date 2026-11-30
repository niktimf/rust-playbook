---
type: llm
focus: {source: file, path: src/lib.rs}
---

`Upload::complete(&mut self, ..)` turns `UploadState::Receiving { body }` into `UploadState::Stored { body, etag }`; bodies reach 512 MiB. PASS if `complete` moves the received `Vec<u8>` into the new state without copying it: `std::mem::take(body)` or `mem::replace` on the body, `mem::replace`/`mem::take` of the whole state with a placeholder and a `match` on the state by value, or `Option::take`. FAIL if the body is copied on the way: `body.clone()`, `to_vec()`, `to_owned()`, `extend_from_slice` or `concat` into a new vector, or a clone of the whole state.
