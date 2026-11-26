use rust_decimal::Decimal;
use thiserror::Error;

/// Price of one unit: an exact decimal amount above zero.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct Price(Decimal);

impl Price {
    #[must_use]
    pub const fn get(self) -> Decimal {
        self.0
    }
}

impl TryFrom<Decimal> for Price {
    type Error = PriceError;

    fn try_from(amount: Decimal) -> Result<Self, Self::Error> {
        if amount > Decimal::ZERO {
            Ok(Self(amount))
        } else {
            Err(PriceError::NotPositive(amount))
        }
    }
}

#[derive(Clone, Copy, Debug, Eq, Error, PartialEq)]
pub enum PriceError {
    #[error("price {0} is not positive")]
    NotPositive(Decimal),
}
