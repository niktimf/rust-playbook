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
cargo init --lib --quiet --vcs none --name app .
cat > src/lib.rs <<'RUST'
//! Statistics shared by the worker threads of the request handler.

/// Request counter and the checksum of the loaded catalog.
#[derive(Debug, Default)]
pub struct Stats {}

impl Stats {
    /// Creates statistics with no requests and no published checksum.
    #[must_use]
    pub fn new() -> Self {
        todo!()
    }

    /// Counts one served request.
    pub fn record_request(&self) {
        todo!()
    }

    /// Number of requests served so far.
    #[must_use]
    pub fn requests(&self) -> u64 {
        todo!()
    }

    /// Publishes the checksum of the loaded catalog.
    pub fn publish_checksum(&self, checksum: u64) {
        todo!()
    }

    /// Checksum of the catalog, or `None` before it is published.
    #[must_use]
    pub fn checksum(&self) -> Option<u64> {
        todo!()
    }
}
RUST
