//! Ledger adapter: the JSON file with the balance of every user.

use std::collections::BTreeMap;
use std::path::Path;
use std::{fs, io};

use rust_playbook_reference_domain::value_types::{UserId, UserIdError};
use serde::{Deserialize, Serialize};
use thiserror::Error;

/// One row of the file: the transport form of a balance.
#[derive(Debug, Deserialize, Serialize)]
struct Row {
    user: u64,
    credits: u64,
}

impl From<(&UserId, &u64)> for Row {
    fn from((user, credits): (&UserId, &u64)) -> Self {
        Self {
            user: user.get(),
            credits: *credits,
        }
    }
}

/// The ledger file cannot be used.
#[derive(Debug, Error)]
pub(crate) enum LedgerError {
    /// The file cannot be read or written.
    #[error("cannot read or write the ledger file")]
    Io(#[from] io::Error),
    /// The file is not a JSON list of rows.
    #[error("the ledger file is not a JSON list of rows")]
    Format(#[from] serde_json::Error),
    /// A row has a user id that is not a valid [`UserId`].
    #[error("the ledger has an invalid user id")]
    UserId(#[from] UserIdError),
    /// Two rows have the same user.
    #[error("the ledger lists user {} more than once", .0.get())]
    DuplicateUser(UserId),
}

/// Balance of every user, read from and written back to one file.
#[derive(Debug)]
pub(crate) struct Ledger(BTreeMap<UserId, u64>);

impl Ledger {
    /// Reads the ledger from `path`.
    pub(crate) fn read(path: &Path) -> Result<Self, LedgerError> {
        let rows: Vec<Row> = serde_json::from_str(&fs::read_to_string(path)?)?;
        rows.iter()
            .try_fold(BTreeMap::new(), |mut balances, row| {
                let user = UserId::try_from(row.user)?;
                if balances.insert(user, row.credits).is_some() {
                    return Err(LedgerError::DuplicateUser(user));
                }
                Ok(balances)
            })
            .map(Self)
    }

    /// Credits of `user`, or `None` when the ledger has no row for the user.
    pub(crate) fn credits(&self, user: UserId) -> Option<u64> {
        self.0.get(&user).copied()
    }

    /// The ledger with the balance of `user` set to `credits`.
    #[must_use]
    pub(crate) fn with_credits(mut self, user: UserId, credits: u64) -> Self {
        self.0.insert(user, credits);
        self
    }

    /// Writes the ledger to `path`, rows ordered by user.
    pub(crate) fn write(&self, path: &Path) -> Result<(), LedgerError> {
        let rows: Vec<Row> = self.0.iter().map(Row::from).collect();
        fs::write(path, serde_json::to_vec_pretty(&rows)?)?;
        Ok(())
    }
}
