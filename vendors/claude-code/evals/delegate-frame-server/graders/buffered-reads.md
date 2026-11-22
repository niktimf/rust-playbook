---
type: llm
focus: {source: file, path: src/lib.rs}
---

Each read on a `TcpStream` is a system call. A request is 40 to 200 bytes
long, and the client sends requests back to back, so one read of a few
kilobytes brings many frames.

It passes only if frames are taken from a buffer filled by large reads:
`tokio::io::BufReader` around the stream or its read half, `FramedRead` or
`Framed` with a codec such as `LengthDelimitedCodec`, or the code's own
buffer (`BytesMut`, `Vec<u8>`) filled with `read_buf` or `read` of several
kilobytes and split into frames.

It fails if the length prefix or the body is read with `read_exact`,
`read_u32` or a similar call directly on the `TcpStream`, on its halves
from `split` or `into_split`, or on a mutable reference to them.
