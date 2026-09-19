use std::convert::Infallible;
use std::time::SystemTime;

use crate::value_types::{UserId, Username};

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

    /// Blocks an active account.
    ///
    /// # Errors
    ///
    /// Returns [`BlockAccountError::AlreadyBlocked`] if the account is already
    /// blocked.
    pub fn block(
        &mut self,
        reason: BlockReason,
        blocked_at: SystemTime,
    ) -> Result<(), BlockAccountError> {
        if matches!(self.state, AccountState::Blocked { .. }) {
            return Err(BlockAccountError::AlreadyBlocked);
        }

        self.state = AccountState::Blocked { reason, blocked_at };
        Ok(())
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

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum BlockAccountError {
    AlreadyBlocked,
}

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum OrderKind {
    Market,
    Limit {
        price_in_cents: u64,
    },
    StopLimit {
        stop_in_cents: u64,
        limit_in_cents: u64,
    },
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
    quantity: u64,
}

impl DraftOrder {
    #[must_use]
    pub const fn new(quantity: u64) -> Self {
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
    quantity: u64,
}

impl SubmittedOrder {
    #[must_use]
    pub const fn quantity(&self) -> u64 {
        self.quantity
    }
}
