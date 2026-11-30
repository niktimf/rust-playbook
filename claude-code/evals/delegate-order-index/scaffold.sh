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
cargo init --lib --quiet --vcs none --name order_index .
cat > src/lib.rs <<'RUST'
//! Order index of the matching engine.
//!
//! The engine runs on Linux x86_64 servers with 256 GB of RAM. The index maps
//! an order id, a random nonzero `u64` assigned by the gateway, to the slot of
//! the order in the order store, a `u32`. It holds up to 500 million live
//! orders: the engine creates it once at start with room for all of them and
//! never resizes it, so the table takes about 16 GB. Lookups, inserts and
//! removals arrive at about five million per second, spread uniformly over the
//! whole table. The latency budget is 2 µs at p99.9 per operation, and it
//! applies from the first operation after a restart: a standby takes over
//! within a second of a failure.

/// Index from order ids to order store slots.
#[derive(Debug)]
pub struct OrderIndex {}
RUST
