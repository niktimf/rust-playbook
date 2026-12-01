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
name = "report-summary"
version = "0.1.0"
edition = "2024"
publish = false

[dependencies]
thiserror = "2"
tokio = { version = "1", features = ["fs", "rt-multi-thread", "macros"] }
TOML

cat > src/lib.rs <<'RUST'
//! Summaries of uploaded payment reports.

use std::path::PathBuf;

use thiserror::Error;

#[derive(Debug, Error)]
pub enum SummaryError {
    #[error("cannot read the report {path}")]
    Read {
        path: PathBuf,
        #[source]
        source: std::io::Error,
    },
    #[error("the summary task failed")]
    Task(#[from] tokio::task::JoinError),
}

/// Totals of a report.
#[derive(Debug, Default, Clone, Copy, PartialEq, Eq)]
pub struct Summary {
    pub rows: u64,
    pub total_cents: u64,
}

impl Summary {
    fn add(self, cents: u64) -> Self {
        Self {
            rows: self.rows + 1,
            total_cents: self.total_cents + cents,
        }
    }
}

/// Reads a report of `id,amount_cents` lines and totals it. Parsing a large
/// upload takes minutes, so it runs on the blocking pool.
pub async fn summarize(path: PathBuf) -> Result<Summary, SummaryError> {
    let text = tokio::fs::read_to_string(&path)
        .await
        .map_err(|source| SummaryError::Read {
            path: path.clone(),
            source,
        })?;
    let summary = tokio::task::spawn_blocking(move || parse_report(&text)).await?;
    Ok(summary)
}

/// Totals the rows after the header; a row without a valid amount counts as
/// zero cents.
pub fn parse_report(text: &str) -> Summary {
    text.lines()
        .skip(1)
        .map(amount_cents)
        .fold(Summary::default(), Summary::add)
}

fn amount_cents(line: &str) -> u64 {
    line.split_once(',')
        .and_then(|(_, amount)| amount.trim().parse().ok())
        .unwrap_or(0)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn header_is_not_a_row() {
        let summary = parse_report("id,amount_cents\n1,250\n2,100\n");

        assert_eq!(summary, Summary { rows: 2, total_cents: 350 });
    }
}
RUST

cargo generate-lockfile --offline > /dev/null 2>&1 || true
