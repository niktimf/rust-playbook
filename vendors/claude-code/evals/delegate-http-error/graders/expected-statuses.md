---
type: llm
focus: {source: file, path: src/http.rs}
---

`PostNotFound` maps to 404, `EmailTaken` to 409 and `InvalidRequest` to 400 (or 422), each with a message that tells the client what is wrong.
