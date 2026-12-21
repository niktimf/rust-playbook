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

mkdir -p src tests/integration_tests

cat > Cargo.toml <<'TOML'
[package]
name = "support-desk"
version = "0.1.0"
edition = "2024"
publish = false

[dependencies]
serde = { version = "1", features = ["derive"] }
serde_json = "1"
thiserror = "2"

[dev-dependencies]
tempfile = "3"
TOML

cat > src/lib.rs <<'RUST'
//! Support desk: blocks customer accounts on request of an operator.

pub mod account;
pub mod app;
pub mod store;
RUST

cat > src/account.rs <<'RUST'
use std::time::SystemTime;

use serde::{Deserialize, Serialize};
use thiserror::Error;

/// Identifier of a customer account.
#[derive(Clone, Copy, Debug, Eq, PartialEq, Serialize, Deserialize)]
pub struct AccountId(pub u64);

/// Why an operator blocked an account; never empty.
#[derive(Clone, Debug, Eq, PartialEq, Serialize, Deserialize)]
pub struct BlockReason(String);

#[derive(Debug, Error, Eq, PartialEq)]
#[error("a block reason cannot be empty")]
pub struct EmptyReason;

impl TryFrom<String> for BlockReason {
    type Error = EmptyReason;

    fn try_from(text: String) -> Result<Self, Self::Error> {
        if text.trim().is_empty() {
            Err(EmptyReason)
        } else {
            Ok(Self(text))
        }
    }
}

impl BlockReason {
    #[must_use]
    pub fn as_str(&self) -> &str {
        &self.0
    }
}

#[derive(Clone, Debug, Eq, PartialEq, Serialize, Deserialize)]
pub enum AccountState {
    Active,
    Blocked { reason: BlockReason, at: SystemTime },
}

#[derive(Debug, Error, Eq, PartialEq)]
pub enum BlockError {
    #[error("the account is already blocked")]
    AlreadyBlocked,
}

#[derive(Clone, Debug, Eq, PartialEq, Serialize, Deserialize)]
pub struct Account {
    id: AccountId,
    state: AccountState,
}

impl Account {
    #[must_use]
    pub const fn active(id: AccountId) -> Self {
        Self { id, state: AccountState::Active }
    }

    #[must_use]
    pub const fn id(&self) -> AccountId {
        self.id
    }

    #[must_use]
    pub const fn state(&self) -> &AccountState {
        &self.state
    }

    /// Blocks an active account.
    ///
    /// # Errors
    ///
    /// [`BlockError::AlreadyBlocked`] if the account is blocked already.
    pub fn block(
        &mut self,
        reason: BlockReason,
        at: SystemTime,
    ) -> Result<(), BlockError> {
        if let AccountState::Blocked { .. } = self.state {
            return Err(BlockError::AlreadyBlocked);
        }
        self.state = AccountState::Blocked { reason, at };
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn reason(text: &str) -> BlockReason {
        BlockReason::try_from(text.to_owned()).unwrap()
    }

    #[test]
    fn active_account_is_blocked_with_the_reason_and_time() {
        let mut sut = Account::active(AccountId(7));

        let result = sut.block(reason("fraud"), SystemTime::UNIX_EPOCH);

        assert_eq!(result, Ok(()));
        assert_eq!(
            sut.state(),
            &AccountState::Blocked {
                reason: reason("fraud"),
                at: SystemTime::UNIX_EPOCH,
            }
        );
    }

    #[test]
    fn blocked_account_cannot_be_blocked_again() {
        let mut sut = Account::active(AccountId(7));
        sut.block(reason("fraud"), SystemTime::UNIX_EPOCH).unwrap();

        let result = sut.block(reason("again"), SystemTime::UNIX_EPOCH);

        assert_eq!(result, Err(BlockError::AlreadyBlocked));
    }
}
RUST

cat > src/store.rs <<'RUST'
use std::fs;
use std::io;
use std::path::{Path, PathBuf};

use thiserror::Error;

use crate::account::{Account, AccountId};

#[derive(Debug, Error)]
pub enum StoreError {
    #[error("cannot read or write {path}")]
    Io { path: PathBuf, source: io::Error },
    #[error("{path} is not a valid account file")]
    Format { path: PathBuf, source: serde_json::Error },
    #[error("account {0:?} does not exist")]
    Missing(AccountId),
}

/// Accounts kept in `accounts.json` of the data directory.
pub struct AccountStore {
    path: PathBuf,
}

impl AccountStore {
    #[must_use]
    pub fn in_dir(dir: &Path) -> Self {
        Self { path: dir.join("accounts.json") }
    }

    /// # Errors
    ///
    /// The file cannot be read or parsed, or has no such account.
    pub fn load(&self, id: AccountId) -> Result<Account, StoreError> {
        let accounts = self.all()?;
        accounts
            .into_iter()
            .find(|account| account.id() == id)
            .ok_or(StoreError::Missing(id))
    }

    /// # Errors
    ///
    /// The file cannot be read, parsed or written.
    pub fn save(&self, changed: &Account) -> Result<(), StoreError> {
        let accounts: Vec<Account> = self
            .all()?
            .into_iter()
            .map(|account| {
                if account.id() == changed.id() {
                    changed.clone()
                } else {
                    account
                }
            })
            .collect();
        let text = serde_json::to_string_pretty(&accounts).map_err(|source| {
            StoreError::Format { path: self.path.clone(), source }
        })?;
        fs::write(&self.path, text)
            .map_err(|source| StoreError::Io { path: self.path.clone(), source })
    }

    fn all(&self) -> Result<Vec<Account>, StoreError> {
        let text = fs::read_to_string(&self.path)
            .map_err(|source| StoreError::Io { path: self.path.clone(), source })?;
        serde_json::from_str(&text)
            .map_err(|source| StoreError::Format { path: self.path.clone(), source })
    }
}
RUST

cat > src/app.rs <<'RUST'
use std::path::Path;
use std::time::SystemTime;

use thiserror::Error;

use crate::account::{AccountId, BlockError, BlockReason};
use crate::store::{AccountStore, StoreError};

/// The support operator who asked for the block.
#[derive(Clone, Debug, Eq, PartialEq)]
pub struct Operator(pub String);

#[derive(Debug, Error)]
pub enum AppError {
    #[error(transparent)]
    Store(#[from] StoreError),
    #[error(transparent)]
    Block(#[from] BlockError),
}

/// Blocks the account `id` in the data directory `dir`.
///
/// # Errors
///
/// The account cannot be loaded or saved, or is blocked already.
pub fn block_account(
    dir: &Path,
    id: AccountId,
    operator: &Operator,
    reason: BlockReason,
    now: SystemTime,
) -> Result<(), AppError> {
    let _ = operator;
    let store = AccountStore::in_dir(dir);
    let mut account = store.load(id)?;
    account.block(reason, now)?;
    store.save(&account)?;
    Ok(())
}
RUST

cat > tests/integration_tests/main.rs <<'RUST'
mod block;
RUST

cat > tests/integration_tests/block.rs <<'RUST'
use std::fs;
use std::time::SystemTime;

use support_desk::account::{Account, AccountId, AccountState, BlockReason};
use support_desk::app::{Operator, block_account};
use support_desk::store::AccountStore;

#[test]
fn operator_blocks_an_active_account_in_the_data_directory() {
    let dir = tempfile::tempdir().unwrap();
    let accounts = vec![Account::active(AccountId(7))];
    fs::write(
        dir.path().join("accounts.json"),
        serde_json::to_string(&accounts).unwrap(),
    )
    .unwrap();
    let reason = BlockReason::try_from("fraud".to_owned()).unwrap();

    block_account(
        dir.path(),
        AccountId(7),
        &Operator("ana".to_owned()),
        reason,
        SystemTime::UNIX_EPOCH,
    )
    .unwrap();

    let stored = AccountStore::in_dir(dir.path()).load(AccountId(7)).unwrap();
    assert!(matches!(stored.state(), AccountState::Blocked { .. }));
}
RUST
