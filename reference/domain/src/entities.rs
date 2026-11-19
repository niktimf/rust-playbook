use std::convert::Infallible;
use std::num::NonZeroU64;
use std::time::SystemTime;

use thiserror::Error;

use crate::value_types::{Price, UserId, Username};

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum Role {
    Admin,
    Moderator,
    User,
}

#[derive(Clone, Debug, Eq, PartialEq)]
pub enum AccountState {
    Active,
    Blocked {
        reason: BlockReason,
        blocked_at: SystemTime,
    },
}

#[derive(Clone, Debug, Eq, PartialEq)]
pub struct BlockReason(String);

impl BlockReason {
    #[must_use]
    pub const fn new(reason: String) -> Self {
        Self(reason)
    }
}

/// Domain event: the account was blocked. The shell turns it into external
/// effects such as a notification.
#[derive(Clone, Debug, Eq, PartialEq)]
pub struct AccountBlocked {
    pub account: UserId,
    pub reason: BlockReason,
    pub blocked_at: SystemTime,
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
        Self {
            id,
            username,
            role,
            state: AccountState::Active,
        }
    }

    /// Tells in advance whether the account can be blocked.
    ///
    /// # Errors
    ///
    /// Returns [`BlockAccountError::AlreadyBlocked`] if the account is already
    /// blocked.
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
        self.state = AccountState::Blocked {
            reason: reason.clone(),
            blocked_at,
        };
        Ok(AccountBlocked {
            account: self.id,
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

#[derive(Clone, Copy, Debug, Eq, Error, PartialEq)]
pub enum BlockAccountError {
    #[error("account is already blocked")]
    AlreadyBlocked,
}

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum OrderKind {
    Market,
    Limit { price: Price },
    StopLimit { stop: Price, limit: Price },
}

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct Session {
    expires_at: SystemTime,
}

impl Session {
    #[must_use]
    pub const fn new(expires_at: SystemTime) -> Self {
        Self { expires_at }
    }

    #[must_use]
    pub fn is_expired_at(self, now: SystemTime) -> bool {
        now >= self.expires_at
    }
}

#[derive(Clone, Debug, Eq, PartialEq)]
pub struct RawLabel(String);

impl std::str::FromStr for RawLabel {
    type Err = Infallible;

    fn from_str(value: &str) -> Result<Self, Self::Err> {
        Ok(Self(value.to_owned()))
    }
}

#[derive(Clone, Debug, Eq, PartialEq)]
pub struct DraftOrder {
    quantity: NonZeroU64,
}

impl DraftOrder {
    #[must_use]
    pub const fn new(quantity: NonZeroU64) -> Self {
        Self { quantity }
    }

    #[must_use]
    pub const fn submit(self) -> SubmittedOrder {
        SubmittedOrder {
            quantity: self.quantity,
        }
    }
}

#[derive(Clone, Debug, Eq, PartialEq)]
pub struct SubmittedOrder {
    quantity: NonZeroU64,
}

impl SubmittedOrder {
    #[must_use]
    pub const fn quantity(&self) -> NonZeroU64 {
        self.quantity
    }
}
