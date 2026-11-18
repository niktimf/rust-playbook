//! Fieldless enums convert to and from text through strum derives; literals
//! with a meaning are named constants next to the code that uses them.

use std::fmt::{self, Display, Formatter};
use std::num::{NonZeroU32, ParseIntError};
use std::str::FromStr;

use strum::{Display, EnumString};
use thiserror::Error;

#[derive(Clone, Copy, Debug, Display, EnumString, Eq, PartialEq)]
#[strum(serialize_all = "SCREAMING_SNAKE_CASE")]
pub enum TransactionStatus {
    Success,
    Failure,
    Pending,
}

/// Transaction identifier written as `TX-` and exactly eight digits.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct TransactionId(NonZeroU32);

impl TransactionId {
    const PREFIX: &str = "TX-";
    const DIGITS: usize = 8;
}

impl FromStr for TransactionId {
    type Err = TransactionIdError;

    fn from_str(text: &str) -> Result<Self, Self::Err> {
        let digits = text
            .strip_prefix(Self::PREFIX)
            .ok_or(TransactionIdError::MissingPrefix)?;
        if digits.len() != Self::DIGITS {
            return Err(TransactionIdError::WrongLength);
        }
        let number = digits
            .parse::<u32>()
            .map_err(TransactionIdError::NotANumber)?;
        NonZeroU32::new(number)
            .map(Self)
            .ok_or(TransactionIdError::Zero)
    }
}

impl Display for TransactionId {
    fn fmt(&self, formatter: &mut Formatter<'_>) -> fmt::Result {
        write!(
            formatter,
            "{}{:0width$}",
            Self::PREFIX,
            self.0,
            width = Self::DIGITS
        )
    }
}

#[derive(Debug, Eq, Error, PartialEq)]
pub enum TransactionIdError {
    #[error("expected the TX- prefix")]
    MissingPrefix,
    #[error("expected eight digits")]
    WrongLength,
    #[error("digits are not a number")]
    NotANumber(#[source] ParseIntError),
    #[error("transaction id must be non-zero")]
    Zero,
}
