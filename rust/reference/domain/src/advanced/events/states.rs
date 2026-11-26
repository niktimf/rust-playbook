use std::num::NonZeroU64;

use thiserror::Error;

use super::event::{Apply, Filled, Submitted};

/// A fill above the quantity that remains.
#[derive(Clone, Copy, Debug, Eq, Error, PartialEq)]
#[error("fill exceeds the remaining quantity")]
pub struct OverFill;

/// Where a fill leaves a working order: a runtime outcome, so an enum.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum AfterFill {
    Working(Working),
    Filled,
}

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

    /// Fills part of the order: the new state and the event to store.
    pub fn fill(
        self,
        quantity: NonZeroU64,
    ) -> Result<(AfterFill, Filled), OverFill> {
        let event = Filled { quantity };
        let next = self.apply(&event)?;
        Ok((next, event))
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
        let after = NonZeroU64::new(left)
            .map_or(AfterFill::Filled, |remaining| {
                AfterFill::Working(Self::with(remaining))
            });
        Ok(after)
    }
}

/// Typestate: an order not submitted yet.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct Draft;

impl Draft {
    /// Submits the order: the new state and the event to store.
    #[must_use]
    pub fn submit(self, quantity: NonZeroU64) -> (Working, Submitted) {
        let event = Submitted { quantity };
        let working = self.apply(&event);
        (working, event)
    }
}

impl Apply<Submitted> for Draft {
    type Next = Working;

    fn apply(self, event: &Submitted) -> Working {
        Working::with(event.quantity)
    }
}
