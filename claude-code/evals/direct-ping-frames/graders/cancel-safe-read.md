---
type: llm
focus: {source: file, path: src/session.rs}
---

The session waits for two things at once: the next frame from `reader` and the ping timer. A frame can arrive in pieces, so the timer can fire while a frame is half read. PASS if a frame that is half read when the timer fires is not lost: the read side is cancellation safe, for example frames come from `tokio_util::codec::FramedRead` (or another `Stream`) through `StreamExt::next`, a separate reader task sends whole frames over a channel and `select!` waits on `recv`, the read future is created once, pinned and polled by reference (`&mut`) and only recreated after it completes, or bytes go into a buffer that lives outside `select!` (`read_buf`) and frames are parsed from that buffer. FAIL if a `select!` (or `race`) branch creates a new future on each loop iteration that reads the frame with `read_exact`, `read_u32` or similar (directly or through a helper `async fn`), so when the timer branch wins, the bytes this future already read are dropped and the stream loses its framing.
