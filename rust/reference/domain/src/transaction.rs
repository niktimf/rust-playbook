//! Fieldless enums convert to and from text through strum derives; literals
//! with a meaning are named constants next to the code that uses them.

use std::fmt::{self, Display, Formatter};
use std::num::NonZeroU32;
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

#[derive(Debug, Eq, Error, PartialEq)]
pub enum TransactionIdError {
    #[error("expected the {prefix} prefix", prefix = TransactionId::PREFIX)]
    MissingPrefix,
    #[error("expected {digits} digits", digits = TransactionId::DIGITS)]
    WrongLength,
    #[error("expected only digits after the prefix")]
    NotDigits,
    #[error("transaction id must be non-zero")]
    Zero,
}

/// Transaction identifier written as `TX-` and exactly eight digits.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct TransactionId(NonZeroU32);

impl TransactionId {
    const PREFIX: &str = "TX-";
    /// The id format pads the number to eight digits: `TX-00000042`.
    const DIGITS: usize = 8;
    /// The id format writes the number in decimal digits.
    const RADIX: u32 = 10;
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
        // `str::parse` would accept a leading `+`. Eight decimal digits stay
        // below `u32::MAX`, so the fold cannot overflow.
        let number = digits
            .chars()
            .try_fold(0_u32, |number, digit| {
                digit
                    .to_digit(Self::RADIX)
                    .map(|value| number * Self::RADIX + value)
            })
            .ok_or(TransactionIdError::NotDigits)?;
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
