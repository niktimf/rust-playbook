use std::num::NonZeroU64;

use crate::value_types::Price;

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum OrderKind {
    Market,
    Limit { price: Price },
    StopLimit { stop: Price, limit: Price },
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
        let quantity = self.quantity;
        SubmittedOrder { quantity }
    }
}
