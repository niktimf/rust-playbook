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
cargo init --lib --quiet --vcs none --name gateway .
cat > src/lib.rs <<'RUST'
//! Per-client rate limiting of the public API gateway.

use std::collections::HashMap;
use std::time::{Duration, Instant};

pub mod admission;

/// Requests one client may make in one window.
pub const LIMIT: u32 = 100;

/// Length of one window.
pub const WINDOW: Duration = Duration::from_secs(1);

/// Whether a request may pass.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Decision {
    Allow,
    Reject,
}

#[derive(Debug)]
struct Window {
    started: Instant,
    used: u32,
}

/// Counts requests per client in fixed one-second windows. Each worker
/// thread owns one limiter.
#[derive(Debug, Default)]
pub struct RateLimiter {
    windows: HashMap<String, Window>,
}

impl RateLimiter {
    /// Counts one request of `client` and decides whether it may pass.
    pub fn check(&mut self, client: &str, now: Instant) -> Decision {
        let window = self
            .windows
            .entry(client.to_owned())
            .or_insert(Window { started: now, used: 0 });
        if now.duration_since(window.started) >= WINDOW {
            window.started = now;
            window.used = 0;
        }
        if window.used < LIMIT {
            window.used += 1;
            Decision::Allow
        } else {
            Decision::Reject
        }
    }

    /// Drops windows that ended before `now`. The worker calls it every ten
    /// seconds.
    pub fn sweep(&mut self, now: Instant) {
        self.windows
            .retain(|_, window| now.duration_since(window.started) < WINDOW);
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn rejects_the_request_after_the_limit() {
        let mut limiter = RateLimiter::default();
        let now = Instant::now();
        for _ in 0..LIMIT {
            assert_eq!(limiter.check("acme", now), Decision::Allow);
        }

        let decision = limiter.check("acme", now);

        assert_eq!(decision, Decision::Reject);
    }

    #[test]
    fn a_new_window_allows_again() {
        let mut limiter = RateLimiter::default();
        let start = Instant::now();
        for _ in 0..=LIMIT {
            limiter.check("acme", start);
        }

        let decision = limiter.check("acme", start + WINDOW);

        assert_eq!(decision, Decision::Allow);
    }
}
RUST
cat > src/admission.rs <<'RUST'
//! Admission of incoming requests: runs for every request before routing.

use std::time::Instant;

use crate::{Decision, RateLimiter};

/// Header that carries the client id. Requests without it share the
/// `anonymous` bucket.
pub const CLIENT_HEADER: &str = "x-client-id";

/// Bucket of requests without a client id.
const ANONYMOUS: &str = "anonymous";

/// Headers of an incoming request, as the HTTP layer hands them over.
pub trait Headers {
    fn get(&self, name: &str) -> Option<&str>;
}

/// Admits or rejects one incoming request.
pub fn admit(
    limiter: &mut RateLimiter,
    headers: &impl Headers,
    now: Instant,
) -> Decision {
    let client = headers.get(CLIENT_HEADER).unwrap_or(ANONYMOUS);
    limiter.check(client, now)
}
RUST
cat > PROFILE.md <<'MD'
# What we measured

Replay of one hour of production traffic on the staging gateway: Linux,
x86_64, 16 worker threads, `perf` installed. About 2 million distinct client
ids an hour, 12 to 40 bytes each.

- samply CPU profile of the worker threads: `RateLimiter::check` takes 27% of
  the samples. Inside it:
  - 61% is `core::hash::sip::Hasher<Sip13Rounds>::write` and `finish`, under
    `HashMap::entry`;
  - 23% is `malloc` and `free`, from `client.to_owned()`;
  - the rest is the table probe.
- p99 of the admission step: 31 µs. The target is 10 µs.

The staging gateway and its traffic are not reachable from your environment.
MD
