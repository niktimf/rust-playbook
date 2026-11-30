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
cargo init --lib --quiet --vcs none --name quote_server .
cat > src/lib.rs <<'RUST'
//! Quote server of the pricing service.
//!
//! A client keeps one TCP connection open and sends requests back to back
//! without waiting for the answers: tens of thousands of requests per second
//! on one connection, each 40 to 200 bytes long. Every request and every
//! response is a frame: a big-endian `u32` length followed by that many bytes
//! of body.

/// Answer to the body of one request.
#[must_use]
pub fn quote(request: &[u8]) -> Vec<u8> {
    // The pricing engine is linked in elsewhere; this stub echoes the request.
    request.to_vec()
}
RUST
