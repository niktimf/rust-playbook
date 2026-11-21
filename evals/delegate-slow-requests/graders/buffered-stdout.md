---
type: llm
focus: {source: file, path: src/main.rs}
---

Rust's `Stdout` is line-buffered even when it is not a terminal:
`println!`, and `writeln!` on `io::stdout()` or on a `StdoutLock`, make one
`write` system call per line. With tens of gigabytes of log that is
millions of system calls.

It passes only if both hold:

- the lines printed to stdout go through a buffer larger than one line:
  `BufWriter` around `io::stdout()` or its lock, or a buffer that the code
  fills and writes in large chunks;
- that buffer is flushed explicitly before the program exits, and the
  error of the flush is returned or reported.

It fails if each matching line is written with `println!` or `print!`, or
with `writeln!` or `write!` directly on `io::stdout()` or a `StdoutLock`,
or if a `BufWriter` is left to flush in `Drop`, which drops the error.
