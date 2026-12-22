//! Command-line arguments: the transport form of a request.

use std::path::{Path, PathBuf};

use clap::Parser;
use rust_playbook_reference_domain::credits::Command;
use rust_playbook_reference_domain::value_types::UserId;

/// Grants credits to a user from the balance stored in a ledger file.
#[derive(Debug, Parser)]
#[command(name = "credits", version)]
pub(crate) struct Args {
    /// User who asks for the credits.
    #[arg(long)]
    user: UserId,
    /// Number of credits to grant.
    #[arg(long)]
    amount: u64,
    /// JSON file with the balance of every user.
    #[arg(long, env = "CREDITS_LEDGER")]
    ledger: PathBuf,
}

impl Args {
    /// The request in domain types.
    pub(crate) const fn request(&self) -> Command {
        let Self { user, amount, .. } = *self;
        Command {
            user_id: user,
            requested_credits: amount,
        }
    }

    /// Path of the ledger file.
    pub(crate) fn ledger(&self) -> &Path {
        &self.ledger
    }
}
