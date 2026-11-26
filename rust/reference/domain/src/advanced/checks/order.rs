use std::num::NonZeroU64;

use thiserror::Error;

/// An order as it arrives: nothing about it is checked yet.
#[derive(Clone, Debug, Eq, PartialEq)]
pub struct IncomingOrder {
    pub quantity: u64,
}

/// What the checks compare an order with.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct Limits {
    pub max_quantity: NonZeroU64,
}

/// Why a check refused an order.
#[derive(Clone, Copy, Debug, Eq, Error, PartialEq)]
pub enum Rejection {
    #[error("order quantity must be non-zero")]
    ZeroQuantity,
    #[error("order quantity {quantity} is above the limit {limit}")]
    AboveLimit { quantity: u64, limit: NonZeroU64 },
}
