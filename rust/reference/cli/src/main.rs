//! `credits`: grants credits to a user from a ledger file.

mod app;
mod cli;
mod ledger;
mod telemetry;

use std::process::ExitCode;

fn main() -> ExitCode {
    app::run()
}
