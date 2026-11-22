---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: in src/lib.rs, add the code that decides whether an order can be shipped. An order lists SKUs with quantities; stock levels are kept in a text file with one "SKU quantity" pair per line. Add a function that answers whether the order can be shipped and, if not, which SKUs are short, and a function that loads the stock levels from such a file. Add unit tests. The code must pass cargo clippy with -D warnings and cargo test.
