#![forbid(unsafe_code)]

use std::error::Error;
use std::fmt::{self, Display, Formatter};
use std::str::FromStr;

use rust_playbook_reference_domain::value_types::{UserId, UserIdError};

#[derive(Debug)]
pub struct RawRequest {
    pub user_id: String,
    pub requested_credits: u64,
}

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct Command {
    pub user_id: UserId,
    pub requested_credits: u64,
}

impl TryFrom<RawRequest> for Command {
    type Error = CommandError;

    fn try_from(raw: RawRequest) -> Result<Self, Self::Error> {
        Ok(Self {
            user_id: UserId::from_str(&raw.user_id)
                .map_err(CommandError::InvalidUserId)?,
            requested_credits: raw.requested_credits,
        })
    }
}

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum Decision {
    Grant { user_id: UserId, credits: u64 },
    Reject { user_id: UserId },
}

#[must_use]
pub const fn decide(command: Command, available_credits: u64) -> Decision {
    if command.requested_credits <= available_credits {
        Decision::Grant {
            user_id: command.user_id,
            credits: command.requested_credits,
        }
    } else {
        Decision::Reject {
            user_id: command.user_id,
        }
    }
}

pub trait EffectSink {
    type Error: Error;

    /// Applies the decision to the external world.
    ///
    /// # Errors
    ///
    /// Returns the adapter-specific error when the effect cannot be applied.
    fn apply(&mut self, decision: Decision) -> Result<(), Self::Error>;
}

/// Parses the request, makes a pure decision, and applies its effect.
///
/// # Errors
///
/// Returns [`ExecuteError::Command`] for invalid input or
/// [`ExecuteError::Effect`] when the external adapter fails.
pub fn execute<S: EffectSink>(
    raw: RawRequest,
    available_credits: u64,
    sink: &mut S,
) -> Result<(), ExecuteError<S::Error>> {
    let command = Command::try_from(raw).map_err(ExecuteError::Command)?;
    let decision = decide(command, available_credits);
    sink.apply(decision).map_err(ExecuteError::Effect)
}

#[derive(Debug)]
pub enum ExecuteError<E> {
    Command(CommandError),
    Effect(E),
}

impl<E: Display> Display for ExecuteError<E> {
    fn fmt(&self, formatter: &mut Formatter<'_>) -> fmt::Result {
        match self {
            Self::Command(error) => {
                write!(formatter, "invalid command: {error}")
            }
            Self::Effect(error) => {
                write!(formatter, "failed to apply decision: {error}")
            }
        }
    }
}

impl<E: Error + 'static> Error for ExecuteError<E> {
    fn source(&self) -> Option<&(dyn Error + 'static)> {
        match self {
            Self::Command(error) => Some(error),
            Self::Effect(error) => Some(error),
        }
    }
}

#[derive(Debug)]
pub enum CommandError {
    InvalidUserId(UserIdError),
}

impl Display for CommandError {
    fn fmt(&self, formatter: &mut Formatter<'_>) -> fmt::Result {
        match self {
            Self::InvalidUserId(error) => {
                write!(formatter, "invalid user id: {error}")
            }
        }
    }
}

impl Error for CommandError {
    fn source(&self) -> Option<&(dyn Error + 'static)> {
        match self {
            Self::InvalidUserId(error) => Some(error),
        }
    }
}
