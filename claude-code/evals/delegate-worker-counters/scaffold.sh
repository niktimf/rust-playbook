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
cargo init --lib --quiet --vcs none --name ingest_stats .
cat > src/lib.rs <<'RUST'
//! Request counters of the ingest service.
//!
//! The service runs on 32- to 64-core machines with one worker thread per
//! core. Each worker handles a few hundred thousand requests per second and
//! records the outcome of every request. A stats thread calls
//! `Stats::snapshot` once per second and exports the totals.

/// Totals over all workers.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub struct Totals {
    pub accepted: u64,
    pub rejected: u64,
}

/// Counters shared by the workers and the stats thread.
#[derive(Debug)]
pub struct Stats {}

impl Stats {
    /// Counters for `workers` worker threads, numbered from 0.
    #[must_use]
    pub fn new(workers: usize) -> Self {
        todo!()
    }

    /// Records a request that worker `worker` accepted.
    pub fn record_accepted(&self, worker: usize) {
        todo!()
    }

    /// Records a request that worker `worker` rejected.
    pub fn record_rejected(&self, worker: usize) {
        todo!()
    }

    /// Totals recorded so far.
    #[must_use]
    pub fn snapshot(&self) -> Totals {
        todo!()
    }
}
RUST
