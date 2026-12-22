use std::time::SystemTime;

use thiserror::Error;

use super::role::Role;
use crate::value_types::{UserId, Username};

#[derive(Clone, Debug, Eq, PartialEq)]
pub struct BlockReason(String);

impl BlockReason {
    #[must_use]
    pub const fn new(reason: String) -> Self {
        Self(reason)
    }
}

#[derive(Clone, Debug, Eq, PartialEq)]
pub enum AccountState {
    Active,
    Blocked {
        reason: BlockReason,
        blocked_at: SystemTime,
    },
}

/// Domain event: the account was blocked. The shell turns it into external
/// effects such as a notification.
#[derive(Clone, Debug, Eq, PartialEq)]
pub struct AccountBlocked {
    pub account: UserId,
    pub reason: BlockReason,
    pub blocked_at: SystemTime,
}

#[derive(Clone, Copy, Debug, Eq, Error, PartialEq)]
pub enum BlockAccountError {
    #[error("account is already blocked")]
    AlreadyBlocked,
}

#[derive(Clone, Debug, Eq, PartialEq)]
pub struct Account {
    id: UserId,
    username: Username,
    role: Role,
    state: AccountState,
}

impl Account {
    #[must_use]
    pub const fn new(id: UserId, username: Username, role: Role) -> Self {
        let state = AccountState::Active;
        Self {
            id,
            username,
            role,
            state,
        }
    }

    /// Tells in advance whether the account can be blocked.
    pub const fn can_block(&self) -> Result<(), BlockAccountError> {
        match self.state {
            AccountState::Active => Ok(()),
            AccountState::Blocked { .. } => {
                Err(BlockAccountError::AlreadyBlocked)
            }
        }
    }

    /// Blocks an active account and returns the event for the shell to
    /// publish.
    ///
    /// # Errors
    ///
    /// Returns the error of [`Account::can_block`].
    pub fn block(
        &mut self,
        reason: BlockReason,
        blocked_at: SystemTime,
    ) -> Result<AccountBlocked, BlockAccountError> {
        self.can_block()?;
        let account = self.id;
        let stored_reason = reason.clone();
        self.state = AccountState::Blocked {
            reason: stored_reason,
            blocked_at,
        };
        Ok(AccountBlocked {
            account,
            reason,
            blocked_at,
        })
    }

    #[must_use]
    pub const fn id(&self) -> UserId {
        self.id
    }

    #[must_use]
    pub const fn username(&self) -> &Username {
        &self.username
    }

    #[must_use]
    pub const fn role(&self) -> Role {
        self.role
    }

    #[must_use]
    pub const fn state(&self) -> &AccountState {
        &self.state
    }
}
