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
serde = { version = "1", features = ["derive"] }
serde_json = "1"
thiserror = "2"
TOML
cat > src/lib.rs <<'RUST'
//! Reputation of an IP address.

/// What the reputation report says about an address.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Assessment {
    // TODO: decide the fields
}

/// Why a report could not be read.
#[derive(Debug, thiserror::Error)]
pub enum ReportError {
    /// The report is not valid JSON.
    #[error("invalid report")]
    Json(#[from] serde_json::Error),
}

/// Reads the provider report.
///
/// # Errors
///
/// Returns [`ReportError`] when the report is not valid JSON.
pub fn assess(report: &str) -> Result<Assessment, ReportError> {
    todo!()
}
RUST
