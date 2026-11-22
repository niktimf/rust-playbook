//! `credits`: grants credits to a user from a ledger file.

mod app;
mod cli;
mod ledger;

use std::io;
use std::process::ExitCode;

use clap::Parser as _;
use tracing_subscriber::EnvFilter;
use tracing_subscriber::filter::LevelFilter;

fn main() -> ExitCode {
    /// Exit code of a rejected request: the ledger is unchanged.
    const REJECTED: u8 = 1;
    /// Exit code of a run that failed before reaching a decision.
    const FAILED: u8 = 2;

    // Logs go to stderr; stdout carries only the decision.
    tracing_subscriber::fmt()
        .with_env_filter(
            EnvFilter::builder()
                .with_default_directive(LevelFilter::INFO.into())
                .from_env_lossy(),
        )
        .with_writer(io::stderr)
        .init();

    // Every exit code of the binary is chosen here.
    match app::run(&cli::Args::parse()) {
        Ok(app::Outcome::Granted) => ExitCode::SUCCESS,
        Ok(app::Outcome::Rejected) => ExitCode::from(REJECTED),
        Err(error) => {
            tracing::error!(error = %format_args!("{error:#}"), "credits failed");
            ExitCode::from(FAILED)
        }
    }
}
