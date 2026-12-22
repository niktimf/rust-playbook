//! Granting credits: a pure decision over a request and the available
//! balance. Reading and writing the balance belong to the shell.

use crate::value_types::UserId;

/// Request to grant credits to one user.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct Command {
    /// User who asks for the credits.
    pub user_id: UserId,
    /// Number of credits asked for.
    pub requested_credits: u64,
}

/// Outcome of a request.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum Decision {
    /// The balance covers the request.
    Grant {
        /// User who receives the credits.
        user_id: UserId,
        /// Number of granted credits.
        credits: u64,
        /// Balance after the grant; the shell stores it.
        remaining_credits: u64,
    },
    /// The balance is smaller than the request; nothing changes.
    Reject {
        /// User whose request is rejected.
        user_id: UserId,
    },
}

/// Decides a request against the credits the user has.
#[must_use]
pub const fn decide(command: Command, available_credits: u64) -> Decision {
    let Command {
        user_id,
        requested_credits,
    } = command;
    match available_credits.checked_sub(requested_credits) {
        Some(remaining_credits) => Decision::Grant {
            user_id,
            credits: requested_credits,
            remaining_credits,
        },
        None => Decision::Reject { user_id },
    }
}
