//! The application: installs logging, handles the request from the command
//! line (read the ledger, decide, store the new balance, report) and chooses
//! the exit code. `main` only calls [`run`].

use std::io::{self, Write as _};
use std::process::ExitCode;

use anyhow::Context as _;
use clap::Parser as _;
use rust_playbook_reference_domain::credits::{Decision, decide};
use tracing::{info, info_span};

use crate::cli::Args;
use crate::ledger::Ledger;
use crate::telemetry;

/// How a run ended; [`run`] turns it into the exit code.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
enum Outcome {
    /// The credits were granted and the new balance stored.
    Granted,
    /// The balance does not cover the request; the ledger is unchanged.
    Rejected,
}

/// Decides one request against the ledger and stores a granted balance.
///
/// # Errors
///
/// Returns the reason when the ledger cannot be read or written, has no row
/// for the user, or stdout is closed.
fn handle(args: &Args) -> anyhow::Result<Outcome> {
    let command = args.request();
    let _span = info_span!("credits", user = command.user_id.get()).entered();
    let ledger = Ledger::read(args.ledger())
        .with_context(|| format!("reading {}", args.ledger().display()))?;
    let available = ledger.credits(command.user_id).with_context(|| {
        format!("user {} is not in the ledger", command.user_id.get())
    })?;
    let mut stdout = io::stdout().lock();
    match decide(command, available) {
        Decision::Grant {
            user_id,
            credits,
            remaining_credits,
        } => {
            ledger
                .with_credits(user_id, remaining_credits)
                .write(args.ledger())
                .with_context(|| {
                    format!("writing {}", args.ledger().display())
                })?;
            info!(credits, remaining_credits, "credits granted");
            writeln!(
                stdout,
                "granted {credits} credits, {remaining_credits} left"
            )?;
            Ok(Outcome::Granted)
        }
        Decision::Reject { .. } => {
            let requested = command.requested_credits;
            info!(requested, available, "credits rejected");
            writeln!(
                stdout,
                "rejected: {requested} credits requested, {available} available"
            )?;
            Ok(Outcome::Rejected)
        }
    }
}

/// Runs the binary: installs the subscriber, handles the request from the
/// command line and chooses the exit code. Every exit code of the binary is
/// chosen here.
pub(crate) fn run() -> ExitCode {
    /// Exit code of a rejected request: the ledger is unchanged. It differs
    /// from `FAILED`, so a script tells a refusal from an error.
    const REJECTED: u8 = 1;
    /// Exit code of a run that ended in an error. 2, the code clap exits
    /// with on arguments it cannot parse, so all failures share one code.
    const FAILED: u8 = 2;

    telemetry::init();
    let args = Args::parse();
    match handle(&args) {
        Ok(Outcome::Granted) => ExitCode::SUCCESS,
        Ok(Outcome::Rejected) => ExitCode::from(REJECTED),
        Err(error) => {
            tracing::error!(error = %format_args!("{error:#}"), "credits failed");
            ExitCode::from(FAILED)
        }
    }
}
