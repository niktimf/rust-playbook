use std::num::{NonZeroU64, ParseIntError};
use std::str::FromStr;

use thiserror::Error;

#[derive(Debug, Eq, Error, PartialEq)]
pub enum UserIdError {
    #[error("user id must be an integer")]
    NotAnInteger(#[source] ParseIntError),
    #[error("user id must be non-zero")]
    Zero,
}

/// Stable domain identifier parsed once at the application boundary.
#[derive(Clone, Copy, Debug, Eq, Hash, Ord, PartialEq, PartialOrd)]
pub struct UserId(NonZeroU64);

impl UserId {
    #[must_use]
    pub const fn get(self) -> u64 {
        self.0.get()
    }
}

impl TryFrom<u64> for UserId {
    type Error = UserIdError;

    fn try_from(value: u64) -> Result<Self, Self::Error> {
        NonZeroU64::new(value).map(Self).ok_or(UserIdError::Zero)
    }
}

impl FromStr for UserId {
    type Err = UserIdError;

    fn from_str(value: &str) -> Result<Self, Self::Err> {
        value
            .parse::<u64>()
            .map_err(UserIdError::NotAnInteger)?
            .try_into()
    }
}

#[derive(Clone, Copy, Debug, Eq, Error, PartialEq)]
pub enum UsernameError {
    #[error("username must contain a non-whitespace character")]
    Blank,
}

#[derive(Clone, Debug, Eq, PartialEq)]
pub struct Username(String);

/// Keeps the text unchanged; text of whitespace only is refused.
impl TryFrom<String> for Username {
    type Error = UsernameError;

    fn try_from(value: String) -> Result<Self, Self::Error> {
        if value.trim().is_empty() {
            return Err(UsernameError::Blank);
        }

        Ok(Self(value))
    }
}

impl FromStr for Username {
    type Err = UsernameError;

    fn from_str(value: &str) -> Result<Self, Self::Err> {
        let name = value.to_owned();
        Self::try_from(name)
    }
}

impl Username {
    #[must_use]
    pub fn as_str(&self) -> &str {
        &self.0
    }
}
