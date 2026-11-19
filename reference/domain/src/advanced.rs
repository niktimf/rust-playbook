use std::fmt;
use std::hash::{Hash, Hasher};
use std::marker::PhantomData;
use std::num::NonZeroU64;

use thiserror::Error;

pub struct Id<Tag> {
    raw: u64,
    marker: PhantomData<fn() -> Tag>,
}

impl<Tag> Id<Tag> {
    #[must_use]
    pub const fn new(raw: u64) -> Self {
        Self {
            raw,
            marker: PhantomData,
        }
    }

    #[must_use]
    pub const fn get(self) -> u64 {
        self.raw
    }
}

impl<Tag> Copy for Id<Tag> {}

impl<Tag> Clone for Id<Tag> {
    fn clone(&self) -> Self {
        *self
    }
}

// Written by hand: a derive would demand the same trait from `Tag`, a
// marker type that never has a value.
impl<Tag> PartialEq for Id<Tag> {
    fn eq(&self, other: &Self) -> bool {
        self.raw == other.raw
    }
}

impl<Tag> Eq for Id<Tag> {}

impl<Tag> Hash for Id<Tag> {
    fn hash<H: Hasher>(&self, state: &mut H) {
        self.raw.hash(state);
    }
}

impl<Tag> fmt::Debug for Id<Tag> {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter.debug_tuple("Id").field(&self.raw).finish()
    }
}

#[derive(Debug)]
pub struct HNil;

#[derive(Debug)]
pub struct HCons<Head, Tail> {
    pub head: Head,
    pub tail: Tail,
}

pub trait HListLength {
    const LENGTH: usize;
}

impl HListLength for HNil {
    const LENGTH: usize = 0;
}

impl<Head, Tail: HListLength> HListLength for HCons<Head, Tail> {
    const LENGTH: usize = 1 + Tail::LENGTH;
}

#[derive(Clone, Debug, Eq, PartialEq)]
pub struct IncomingOrder {
    pub quantity: u64,
}

#[derive(Debug)]
pub struct Parsed;

#[derive(Debug)]
pub struct RiskChecked;

#[derive(Clone, Debug, Eq, PartialEq)]
pub struct Valid<Proofs> {
    order: IncomingOrder,
    proofs: PhantomData<fn() -> Proofs>,
}

impl Valid<(Parsed, RiskChecked)> {
    /// Proves the local parsing and risk invariants required by this example.
    ///
    /// # Errors
    ///
    /// Returns [`ValidationError::ZeroQuantity`] for an empty order.
    pub fn try_new(order: IncomingOrder) -> Result<Self, ValidationError> {
        if order.quantity == 0 {
            return Err(ValidationError::ZeroQuantity);
        }

        Ok(Self {
            order,
            proofs: PhantomData,
        })
    }

    #[must_use]
    pub const fn order(&self) -> &IncomingOrder {
        &self.order
    }
}

#[derive(Clone, Copy, Debug, Eq, Error, PartialEq)]
pub enum ValidationError {
    #[error("order quantity must be non-zero")]
    ZeroQuantity,
}

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum OrderState {
    Draft,
    Working { remaining: NonZeroU64 },
    Filled,
}

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum OrderEvent {
    Submitted { quantity: NonZeroU64 },
    Filled { quantity: NonZeroU64 },
}

#[derive(Clone, Copy, Debug, Eq, Error, PartialEq)]
pub enum ReplayError {
    #[error("event does not apply to the order state")]
    InvalidTransition,
    #[error("fill exceeds the remaining quantity")]
    QuantityExceedsRemainder,
}

/// Applies one stored event to a runtime state.
///
/// # Errors
///
/// Returns [`ReplayError`] when the event is not valid for the supplied state
/// or fills more than the remaining quantity.
pub const fn replay(
    state: OrderState,
    event: OrderEvent,
) -> Result<OrderState, ReplayError> {
    match (state, event) {
        (OrderState::Draft, OrderEvent::Submitted { quantity }) => {
            Ok(OrderState::Working {
                remaining: quantity,
            })
        }
        (
            OrderState::Working { remaining },
            OrderEvent::Filled { quantity },
        ) => match remaining.get().checked_sub(quantity.get()) {
            None => Err(ReplayError::QuantityExceedsRemainder),
            Some(left) => match NonZeroU64::new(left) {
                Some(remaining) => Ok(OrderState::Working { remaining }),
                None => Ok(OrderState::Filled),
            },
        },
        _ => Err(ReplayError::InvalidTransition),
    }
}
