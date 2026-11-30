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
name = "expense-report"
version = "0.1.0"
edition = "2024"
publish = false

[dependencies]
anyhow = "1"
clap = { version = "4", features = ["derive"] }
serde = { version = "1", features = ["derive"] }
serde_json = "1"
TOML

cat > src/main.rs <<'RUST'
mod app;
mod cli;
mod report;

use std::process::ExitCode;

fn main() -> ExitCode {
    app::run()
}
RUST

cat > src/cli.rs <<'RUST'
use std::path::PathBuf;

use clap::Parser;

/// Prints the expense report of one month from a ledger file.
#[derive(Debug, Parser)]
pub(crate) struct Args {
    /// Ledger file: one `category,amount_cents` line per category.
    pub(crate) ledger: PathBuf,
    /// Month of the report, `YYYY-MM`.
    #[arg(long)]
    pub(crate) month: String,
}
RUST

cat > src/report.rs <<'RUST'
//! The monthly expense report and its printed form.

/// Expenses of one category in the month.
#[derive(Debug, Clone, PartialEq, Eq)]
pub(crate) struct Line {
    pub(crate) category: String,
    pub(crate) amount_cents: u64,
}

/// Expenses of a month, one line per category, in the order of the ledger.
#[derive(Debug, Clone, PartialEq, Eq)]
pub(crate) struct MonthlyReport {
    pub(crate) month: String,
    pub(crate) lines: Vec<Line>,
}

impl MonthlyReport {
    pub(crate) fn total_cents(&self) -> u64 {
        self.lines.iter().map(|line| line.amount_cents).sum()
    }
}

/// The text the CLI prints: a header, one aligned row per category and the
/// total.
pub(crate) fn render_text(report: &MonthlyReport) -> String {
    let header = format!("Expenses {}\n", report.month);
    let rows = report
        .lines
        .iter()
        .map(|line| row(&line.category, line.amount_cents));
    let total = row("total", report.total_cents());
    std::iter::once(header)
        .chain(rows)
        .chain(std::iter::once(total))
        .collect()
}

fn row(label: &str, amount_cents: u64) -> String {
    const CENTS_PER_UNIT: u64 = 100;
    let units = amount_cents / CENTS_PER_UNIT;
    let cents = amount_cents % CENTS_PER_UNIT;
    format!("{label:<16}{units:>9}.{cents:02}\n")
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn text_lists_categories_and_total() {
        let report = MonthlyReport {
            month: "2026-11".to_owned(),
            lines: vec![
                Line { category: "rent".to_owned(), amount_cents: 100_000 },
                Line { category: "food".to_owned(), amount_cents: 23_450 },
            ],
        };

        let text = render_text(&report);

        assert_eq!(
            text,
            "Expenses 2026-11\n\
             rent                 1000.00\n\
             food                  234.50\n\
             total                1234.50\n"
        );
    }
}
RUST

cat > src/app.rs <<'RUST'
//! Reads the ledger, builds the report and prints it.

use std::io::Write;
use std::process::ExitCode;

use anyhow::Context;
use clap::Parser;

use crate::cli::Args;
use crate::report::{self, Line, MonthlyReport};

pub(crate) fn run() -> ExitCode {
    let args = Args::parse();
    match report_text(&args) {
        Ok(text) => match std::io::stdout().write_all(text.as_bytes()) {
            Ok(()) => ExitCode::SUCCESS,
            Err(_) => ExitCode::FAILURE,
        },
        Err(error) => {
            let _ = writeln!(std::io::stderr(), "error: {error:#}");
            ExitCode::FAILURE
        }
    }
}

fn report_text(args: &Args) -> anyhow::Result<String> {
    let ledger = std::fs::read_to_string(&args.ledger)
        .with_context(|| format!("reading {}", args.ledger.display()))?;
    let lines = ledger
        .lines()
        .filter(|line| !line.trim().is_empty())
        .map(parse_line)
        .collect::<anyhow::Result<Vec<_>>>()?;
    let month = args.month.clone();
    let report = MonthlyReport { month, lines };
    Ok(report::render_text(&report))
}

fn parse_line(line: &str) -> anyhow::Result<Line> {
    let (category, amount) = line
        .split_once(',')
        .with_context(|| format!("no comma in ledger line {line:?}"))?;
    let category = category.trim().to_owned();
    let amount_cents = amount
        .trim()
        .parse()
        .with_context(|| format!("bad amount in ledger line {line:?}"))?;
    Ok(Line { category, amount_cents })
}
RUST
