//! Fieldless enums convert to and from text through strum derives; literals
//! with a meaning are named constants next to the code that uses them.

use std::error::Error;
use std::fmt::{self, Display, Formatter};
use std::num::{NonZeroU32, ParseIntError};
use std::str::FromStr;

use strum::{Display, EnumString};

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

#[derive(Debug, Eq, PartialEq)]
pub enum TransactionIdError {
    MissingPrefix,
    WrongLength,
    NotANumber(ParseIntError),
    Zero,
}

impl Display for TransactionIdError {
    fn fmt(&self, formatter: &mut Formatter<'_>) -> fmt::Result {
        match self {
            Self::MissingPrefix => {
                formatter.write_str("expected the TX- prefix")
            }
            Self::WrongLength => formatter.write_str("expected eight digits"),
            Self::NotANumber(_) => {
                formatter.write_str("digits are not a number")
            }
            Self::Zero => {
                formatter.write_str("transaction id must be non-zero")
            }
        }
    }
}

impl Error for TransactionIdError {
    fn source(&self) -> Option<&(dyn Error + 'static)> {
        match self {
            Self::NotANumber(error) => Some(error),
            Self::MissingPrefix | Self::WrongLength | Self::Zero => None,
        }
    }
}
