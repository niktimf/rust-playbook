//! Event sourcing over typestates: the write side applies events to typed
//! states, replay rebuilds a runtime state from stored events.

use std::num::NonZeroU64;

use thiserror::Error;

/// Event: the order was submitted for `quantity`.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct Submitted {
    pub quantity: NonZeroU64,
}

/// Event: `quantity` of the order was filled.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct Filled {
    pub quantity: NonZeroU64,
}

/// A stored event with the full data that replay needs.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum OrderEvent {
    Submitted(Submitted),
    Filled(Filled),
}

impl From<Submitted> for OrderEvent {
    fn from(event: Submitted) -> Self {
        Self::Submitted(event)
    }
}

impl From<Filled> for OrderEvent {
    fn from(event: Filled) -> Self {
        Self::Filled(event)
    }
}

/// A transition that the event `E` makes from this typestate. The write
/// side and replay share it, so the two cannot disagree.
pub trait Apply<E> {
    type Next;

    fn apply(self, event: &E) -> Self::Next;
}

/// Typestate: an order not submitted yet.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct Draft;

/// Typestate: a submitted order with a quantity still to fill.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct Working {
    remaining: NonZeroU64,
}

impl Working {
    #[must_use]
    pub const fn with(remaining: NonZeroU64) -> Self {
        Self { remaining }
    }

    #[must_use]
    pub const fn remaining(self) -> NonZeroU64 {
        self.remaining
    }

    /// Fills part of the order: the new state and the event to store.
    pub fn fill(
        self,
        quantity: NonZeroU64,
    ) -> Result<(AfterFill, Filled), OverFill> {
        let event = Filled { quantity };
        Ok((self.apply(&event)?, event))
    }
}

/// Where a fill leaves a working order: a runtime outcome, so an enum.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum AfterFill {
    Working(Working),
    Filled,
}

/// A fill above the quantity that remains.
#[derive(Clone, Copy, Debug, Eq, Error, PartialEq)]
#[error("fill exceeds the remaining quantity")]
pub struct OverFill;

impl Apply<Submitted> for Draft {
    type Next = Working;

    fn apply(self, event: &Submitted) -> Working {
        Working::with(event.quantity)
    }
}

impl Apply<Filled> for Working {
    type Next = Result<AfterFill, OverFill>;

    fn apply(self, event: &Filled) -> Self::Next {
        let left = self
            .remaining
            .get()
            .checked_sub(event.quantity.get())
            .ok_or(OverFill)?;
        Ok(NonZeroU64::new(left).map_or(AfterFill::Filled, |remaining| {
            AfterFill::Working(Self::with(remaining))
        }))
    }
}

impl Draft {
    /// Submits the order: the new state and the event to store.
    #[must_use]
    pub fn submit(self, quantity: NonZeroU64) -> (Working, Submitted) {
        let event = Submitted { quantity };
        (self.apply(&event), event)
    }
}

/// The current state of an order rebuilt from stored events. Stored data is
/// not trusted, so the state is a runtime enum.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum OrderState {
    Draft(Draft),
    Working(Working),
    Filled,
}

impl From<AfterFill> for OrderState {
    fn from(state: AfterFill) -> Self {
        match state {
            AfterFill::Working(working) => Self::Working(working),
            AfterFill::Filled => Self::Filled,
        }
    }
}

/// A stored history that the order cannot have.
#[derive(Clone, Copy, Debug, Eq, Error, PartialEq)]
pub enum ReplayError {
    #[error("event does not apply to the order state")]
    InvalidTransition,
    #[error("fill exceeds the remaining quantity")]
    QuantityExceedsRemainder,
}

impl From<OverFill> for ReplayError {
    fn from(_: OverFill) -> Self {
        Self::QuantityExceedsRemainder
    }
}

/// Applies one stored event. Every pair of state and event is listed, so a
/// new event or state does not compile until replay handles it; an allowed
/// pair delegates to the same [`Apply`] as the write side.
pub fn replay(
    state: OrderState,
    event: OrderEvent,
) -> Result<OrderState, ReplayError> {
    match (state, event) {
        (OrderState::Draft(draft), OrderEvent::Submitted(event)) => {
            Ok(OrderState::Working(draft.apply(&event)))
        }
        (OrderState::Working(working), OrderEvent::Filled(event)) => {
            Ok(working.apply(&event)?.into())
        }
        (OrderState::Draft(_), OrderEvent::Filled(_))
        | (OrderState::Working(_), OrderEvent::Submitted(_))
        | (OrderState::Filled, _) => Err(ReplayError::InvalidTransition),
    }
}
