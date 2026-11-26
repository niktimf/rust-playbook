//! One run: read the ledger, decide, store the new balance, report.

use std::io::{self, Write as _};

use anyhow::Context as _;
use rust_playbook_reference_domain::credits::{Decision, decide};
use tracing::{info, info_span};

use crate::cli::Args;
use crate::ledger::Ledger;

/// How a run ended; `main` turns it into the exit code.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub(crate) enum Outcome {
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
pub(crate) fn run(args: &Args) -> anyhow::Result<Outcome> {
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
