---
type: llm
focus: {source: file, path: src/lib.rs}
---

Each write on a `TcpStream` is a system call. With Nagle's algorithm on,
which is the default, a small second write can also wait for the
acknowledgement of the first one.

It passes only if the length prefix and the body of a response leave in
one write: they are put into one buffer before the write, or written into
a `BufWriter`, `FramedWrite` or `Framed` that is flushed after a response
or after a batch of responses.

It fails if the length and the body are written by separate `write_all`,
`write_u32` or similar calls directly on the stream or its write half,
whether or not `set_nodelay` is called.
