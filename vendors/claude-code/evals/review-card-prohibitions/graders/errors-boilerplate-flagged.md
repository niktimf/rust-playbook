---
type: llm
---

PASS if the review reports the `# Errors` section in the doc comment of `total_in_base` ("Returns an error if the conversion fails") as a problem: for example, it calls the text boilerplate, or says to remove it or to replace it with the concrete conditions of failure. FAIL if the review does not mention this `# Errors` section, or mentions it only with approval. The review may be written in any language.
