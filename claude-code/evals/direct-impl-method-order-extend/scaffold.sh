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

use std::cmp::Reverse;
use std::fmt::Write as _;

use crate::{CheckResult, Status};

/// The results of one run.
#[derive(Debug, Clone)]
pub struct Report {
    results: Vec<CheckResult>,
}

impl Report {
    #[must_use]
    pub const fn new(results: Vec<CheckResult>) -> Self {
        Self { results }
    }

    /// The worst status of all results; `Ok` when there are none.
    #[must_use]
    pub fn overall(&self) -> Status {
        self.results
            .iter()
            .map(|result| result.status)
            .max()
            .unwrap_or(Status::Ok)
    }

    /// A plain-text table, failures first, then by name.
    #[must_use]
    pub fn table(&self) -> String {
        let rows = self.sorted();
        let width = rows
            .iter()
            .map(|result| result.name.len())
            .max()
            .unwrap_or(0);
        rows.iter().fold(String::new(), |mut table, result| {
            let _ = writeln!(
                table,
                "{:<width$}  {:<4}  {}",
                result.name,
                Self::label(result.status),
                result.detail
            );
            table
        })
    }

    fn sorted(&self) -> Vec<&CheckResult> {
        let mut rows: Vec<&CheckResult> = self.results.iter().collect();
        rows.sort_by_key(|result| (Reverse(result.status), result.name.clone()));
        rows
    }

    const fn label(status: Status) -> &'static str {
        match status {
            Status::Ok => "ok",
            Status::Warn => "warn",
            Status::Fail => "fail",
        }
    }
}
RUST
cargo generate-lockfile --offline > /dev/null 2>&1 || true
