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
cargo init --lib --quiet --vcs none --name shard_engine .
cat > src/lib.rs <<'RUST'
//! In-memory counter engine of the metrics service.
//!
//! The service runs on Linux, on dual-socket servers with 2 x 32 cores and
//! 512 GB of RAM. At start the engine loads a snapshot directory with one
//! file per shard: 64 shards, `shard-00.bin` to `shard-63.bin`, about 1.5 GB
//! each, every file a flat array of little-endian `u64` counters. Shard `i`
//! belongs to worker thread `i`: only that worker reads and updates it, all
//! day, at a high rate. Requests reach the owning worker through a channel.

/// Running engine: one worker thread per shard.
#[derive(Debug)]
pub struct Engine {}
RUST
