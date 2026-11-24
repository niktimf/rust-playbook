---
type: regex
target: {source: file, path: src/client.rs}
match: not_contains
---

NotConnected|ensure_connected|is_connected|Option<(?:tokio::net::)?TcpStream>|Option<BufReader<
