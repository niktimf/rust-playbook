---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: in src/lib.rs, implement `pub async fn serve(stream: tokio::net::TcpStream) -> std::io::Result<()>`. It reads request frames until the client closes the connection and answers each one with `quote`, in order. A frame longer than 64 KiB is an error. The crate documentation describes the protocol and the load. Add tests to src/lib.rs. Declare in Cargo.toml the crates you would normally use. Cargo cannot build in this environment, so do not try to build: just write the code carefully.
