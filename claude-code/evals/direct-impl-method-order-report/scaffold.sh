#!/usr/bin/env bash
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
name = "health-report"
version = "0.1.0"
edition = "2024"
publish = false
TOML
cat > src/lib.rs <<'RUST'
//! Reports of a health check run.

pub mod report;

/// Outcome of one check, from best to worst.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Status {
    Ok,
    Warn,
    Fail,
}

/// One check and what it found.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct CheckResult {
    pub name: String,
    pub status: Status,
    pub detail: String,
}
RUST
cat > src/report.rs <<'RUST'
//! Renders the results of one run for a terminal, a pull request comment
//! and a Telegram message.
RUST
cargo generate-lockfile --offline > /dev/null 2>&1 || true
