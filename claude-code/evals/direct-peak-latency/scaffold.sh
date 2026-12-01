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

mkdir -p src

cat > Cargo.toml <<'TOML'
[package]
name = "latency-stats"
version = "0.1.0"
edition = "2024"
publish = false
TOML

cat > src/lib.rs <<'RUST'
//! Request statistics of the proxy.

pub mod stats;
RUST

cat > src/stats.rs <<'RUST'
//! Latency statistics that the worker threads of the proxy share.

use std::sync::atomic::{AtomicU64, Ordering};
use std::time::Duration;

/// Counters that every worker updates after each request. All workers
/// share one `Stats` through `&Stats`.
#[derive(Debug, Default)]
pub struct Stats {
    requests: AtomicU64,
    total_micros: AtomicU64,
}

impl Stats {
    /// Counts one request that took `latency`.
    pub fn record(&self, latency: Duration) {
        let micros = u64::try_from(latency.as_micros()).unwrap_or(u64::MAX);
        self.requests.fetch_add(1, Ordering::Relaxed);
        self.total_micros.fetch_add(micros, Ordering::Relaxed);
    }

    /// Number of requests counted so far.
    pub fn requests(&self) -> u64 {
        self.requests.load(Ordering::Relaxed)
    }

    /// Mean latency, or `None` before the first request.
    pub fn mean(&self) -> Option<Duration> {
        let requests = self.requests();
        let total = self.total_micros.load(Ordering::Relaxed);
        (requests > 0).then(|| Duration::from_micros(total / requests))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn mean_is_none_before_the_first_request() {
        let stats = Stats::default();

        assert_eq!(stats.mean(), None);
    }

    #[test]
    fn mean_divides_the_total_by_the_count() {
        let stats = Stats::default();
        stats.record(Duration::from_micros(100));
        stats.record(Duration::from_micros(300));

        assert_eq!(stats.mean(), Some(Duration::from_micros(200)));
    }
}
RUST

cat > src/main.rs <<'RUST'
use std::thread;
use std::time::Duration;

use latency_stats::stats::Stats;

const WORKERS: u64 = 8;
const REQUESTS_PER_WORKER: u64 = 1_000;

fn main() {
    let stats = Stats::default();
    thread::scope(|scope| {
        for worker in 0..WORKERS {
            let stats = &stats;
            scope.spawn(move || {
                for request in 0..REQUESTS_PER_WORKER {
                    // Simulated latency of one proxied request.
                    let micros = (worker * 7_919 + request * 104_729) % 50_000;
                    stats.record(Duration::from_micros(micros));
                }
            });
        }
    });
    println!("requests: {}", stats.requests());
    if let Some(mean) = stats.mean() {
        println!("mean: {mean:?}");
    }
}
RUST
