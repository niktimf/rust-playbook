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
cargo init --lib --quiet --vcs none --name metrics_report .
cat > src/lib.rs <<'RUST'
//! Dashboard report of the metrics service.
//!
//! The service keeps the last hour of request samples in memory: about 50
//! million `Sample`s in one `Vec`, 3.6 GB. Once a minute it builds a `Report`
//! for the dashboard: for every field of `Sample`, the minimum, the maximum,
//! the sum and the number of nonzero values. The report must be ready within
//! two seconds. The server has 8 cores, and ingestion keeps most of them busy.

/// One request handled by the service.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub struct Sample {
    pub latency_us: u64,
    pub queue_us: u64,
    pub bytes_in: u64,
    pub bytes_out: u64,
    pub rows_read: u64,
    pub rows_written: u64,
    pub cache_hits: u32,
    pub cache_misses: u32,
    pub retries: u32,
    pub errors: u32,
    pub status: u32,
    pub shard: u32,
}

/// Statistics of one field over all samples.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct FieldStats {
    pub min: u64,
    pub max: u64,
    pub sum: u128,
    pub nonzero: u64,
}

/// Statistics of every field of `Sample`.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Report {
    pub latency_us: FieldStats,
    pub queue_us: FieldStats,
    pub bytes_in: FieldStats,
    pub bytes_out: FieldStats,
    pub rows_read: FieldStats,
    pub rows_written: FieldStats,
    pub cache_hits: FieldStats,
    pub cache_misses: FieldStats,
    pub retries: FieldStats,
    pub errors: FieldStats,
    pub status: FieldStats,
    pub shard: FieldStats,
}

/// Builds the report over `samples`; `None` when there are no samples.
#[must_use]
pub fn report(samples: &[Sample]) -> Option<Report> {
    todo!()
}
RUST
