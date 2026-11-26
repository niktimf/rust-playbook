use thiserror::Error;

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct Percentage(u8);

/// A percentage in the inclusive range `0..=100`.
impl TryFrom<u8> for Percentage {
    type Error = PercentageError;

    fn try_from(value: u8) -> Result<Self, Self::Error> {
        (value <= Self::MAX)
            .then_some(Self(value))
            .ok_or(PercentageError::OutOfRange(value))
    }
}

impl Percentage {
    const MAX: u8 = 100;

    /// Adds two percentages while preserving the valid range.
    ///
    /// # Errors
    ///
    /// Returns an error when integer addition overflows or the result is above
    /// `100`.
    pub fn checked_add(self, other: Self) -> Result<Self, PercentageError> {
        self.0
            .checked_add(other.0)
            .ok_or(PercentageError::Overflow)
            .and_then(Self::try_from)
    }
}

#[derive(Clone, Copy, Debug, Eq, Error, PartialEq)]
pub enum PercentageError {
    #[error("percentage {0} is above {max}", max = Percentage::MAX)]
    OutOfRange(u8),
    #[error("percentage addition overflowed")]
    Overflow,
}
