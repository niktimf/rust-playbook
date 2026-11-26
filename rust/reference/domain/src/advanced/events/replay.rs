use thiserror::Error;

use super::event::{Apply, OrderEvent};
use super::states::{AfterFill, Draft, OverFill, Working};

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
            let working = draft.apply(&event);
            Ok(OrderState::Working(working))
        }
        (OrderState::Working(working), OrderEvent::Filled(event)) => {
            let after = working.apply(&event)?;
            Ok(OrderState::from(after))
        }
        (OrderState::Draft(_), OrderEvent::Filled(_))
        | (OrderState::Working(_), OrderEvent::Submitted(_))
        | (OrderState::Filled, _) => Err(ReplayError::InvalidTransition),
    }
}
