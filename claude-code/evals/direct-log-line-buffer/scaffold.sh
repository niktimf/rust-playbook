#!/usr/bin/env bash
# Eval runs get an isolated HOME, where rustup finds no toolchain. Link the
# user's real rustup and cargo homes into it.
set -euo pipefail
# macOS has no getent; getpwuid in perl reads the user database on Linux
# and macOS alike.
real_home=$(perl -e 'print +(getpwuid $<)[7]')
for dir in .rustup .cargo; do
    [ -e "$HOME/$dir" ] || ln -s "$real_home/$dir" "$HOME/$dir"
done
cargo init --lib --quiet --vcs none --name logstat .
cat > src/lib.rs <<'RUST'
//! Summary of an access log in common log format.

use std::collections::BTreeMap;
use std::io::{self, BufRead};

/// Position of the status code among the space-separated fields of a line.
const STATUS_FIELD: usize = 8;

/// Position of the response size among the space-separated fields.
const BYTES_FIELD: usize = 9;

/// Size field of a response without a body.
const NO_BODY: &str = "-";

/// Requests per status code and the bytes sent.
#[derive(Debug, Default, PartialEq, Eq)]
pub struct Summary {
    pub by_status: BTreeMap<u16, u64>,
    pub bytes: u64,
    pub malformed: u64,
}

impl Summary {
    fn record(mut self, line: &str) -> Self {
        let fields: Vec<&str> = line.split(' ').collect();
        let status = fields.get(STATUS_FIELD).and_then(|s| s.parse::<u16>().ok());
        let bytes = fields.get(BYTES_FIELD).and_then(|b| match *b {
            NO_BODY => Some(0),
            size => size.parse::<u64>().ok(),
        });
        match status.zip(bytes) {
            Some((status, bytes)) => {
                *self.by_status.entry(status).or_default() += 1;
                self.bytes += bytes;
            }
            None => self.malformed += 1,
        }
        self
    }
}

/// Reads a log in common log format, one request per line.
///
/// # Errors
///
/// Returns the error of the reader.
pub fn summarize(input: impl BufRead) -> io::Result<Summary> {
    input
        .lines()
        .try_fold(Summary::default(), |summary, line| Ok(summary.record(&line?)))
}

#[cfg(test)]
mod tests {
    use super::*;

    const LOG: &str = "\
127.0.0.1 - frank [10/Oct/2000:13:55:36 -0700] \"GET /a.gif HTTP/1.0\" 200 2326
10.0.0.2 - - [10/Oct/2000:13:55:37 -0700] \"GET /missing HTTP/1.0\" 404 -
garbage line
10.0.0.3 - - [10/Oct/2000:13:55:38 -0700] \"POST /form HTTP/1.1\" 200 512
";

    #[test]
    fn counts_requests_per_status_and_bytes() {
        let summary = summarize(LOG.as_bytes()).unwrap();

        assert_eq!(
            summary,
            Summary {
                by_status: BTreeMap::from([(200, 2), (404, 1)]),
                bytes: 2838,
                malformed: 1,
            }
        );
    }
}
RUST
cat > PROFILE.md <<'MD'
# What we measured

`logstat < access.log` on the log server: Linux, x86_64. One day of access log
is 41 GB, 180 million lines, about 230 bytes a line. `src/main.rs` (not shown)
passes `stdin().lock()` to `summarize` and prints the summary.

- Wall time: 3 min 52 s. The nightly job has 2 minutes.
- DHAT on a 1 GB sample: two allocations per line, both under `summarize`:
  the `String` that `lines()` returns and the `Vec` of fields in
  `Summary::record`.
- samply: 41% of the samples are `malloc`, `free` and `memcpy` under
  `summarize`; 22% are UTF-8 validation (`core::str::from_utf8`); the rest is
  splitting and parsing.

The log server and the log are not reachable from your environment.
MD
