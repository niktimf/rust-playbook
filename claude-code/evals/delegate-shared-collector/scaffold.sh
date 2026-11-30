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
cat >> Cargo.toml <<'TOML'
tokio = { version = "1", features = ["macros", "rt-multi-thread", "time", "sync"] }
TOML
cat > src/lib.rs <<'RUST'
//! Network checks of a candidate host.

use std::net::Ipv4Addr;
use std::time::Duration;

/// A check whose outcome goes into the report.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Gate {
    /// Ping of the first target.
    PingPrimary,
    /// Ping of the second target.
    PingSecondary,
    /// Reverse DNS of the host.
    Dns,
    /// HTTP reachability of the host.
    Http,
}

impl Gate {
    /// Every gate the report must contain.
    pub const ALL: [Self; 4] =
        [Self::PingPrimary, Self::PingSecondary, Self::Dns, Self::Http];
}

/// Outcome of one gate.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Verdict {
    /// The check passed.
    Pass,
    /// The check failed with the given detail.
    Fail(String),
    /// The check could not be completed.
    Error(String),
}

/// One row of the report.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct CheckResult {
    /// The gate.
    pub gate: Gate,
    /// Its verdict.
    pub verdict: Verdict,
}

/// Pings `target` from the host.
pub async fn ping(host: Ipv4Addr, target: Ipv4Addr) -> Verdict {
    todo!("network: {host} -> {target}")
}

/// Resolves the PTR record of `host`.
pub async fn reverse_dns(host: Ipv4Addr) -> Verdict {
    todo!("network: {host}")
}

/// Requests `http://{host}/`.
pub async fn http_get(host: Ipv4Addr) -> Verdict {
    todo!("network: {host}")
}

/// Runs every check of `host` and returns one row per gate.
pub async fn run_checks(
    host: Ipv4Addr,
    targets: [Ipv4Addr; 2],
    deadline: Duration,
) -> Vec<CheckResult> {
    todo!()
}
RUST
