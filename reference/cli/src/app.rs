//! One run: read the ledger, decide, store the new balance, report.

use std::io::{self, Write as _};
use std::process::ExitCode;

use anyhow::Context as _;
use rust_playbook_reference_domain::credits::{Decision, decide};
use tracing::{info, info_span};

use crate::cli::Args;
use crate::ledger::Ledger;

/// How a run ended; `main` turns it into the exit code.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum Outcome {
    /// The credits were granted and the new balance stored.
    Granted,
    /// The balance does not cover the request; the ledger is unchanged.
    Rejected,
}

impl Outcome {
    /// Exit code of a rejected request; a failed run exits with 2.
    const REJECTED_CODE: u8 = 1;
}

impl From<Outcome> for ExitCode {
    fn from(outcome: Outcome) -> Self {
        match outcome {
            Outcome::Granted => Self::SUCCESS,
            Outcome::Rejected => Self::from(Outcome::REJECTED_CODE),
        }
    }
}

/// Decides one request against the ledger and stores a granted balance.
///
/// # Errors
///
/// Returns the reason when the ledger cannot be read or written, has no row
/// for the user, or stdout is closed.
pub fn run(args: &Args) -> anyhow::Result<Outcome> {
    let command = args.command();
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
