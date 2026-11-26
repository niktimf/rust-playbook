//! Event sourcing over typestates: the write side applies events to typed
//! states, replay rebuilds a runtime state from stored events.

mod event;
mod replay;
mod states;

pub use event::{Apply, Filled, OrderEvent, Submitted};
pub use replay::{OrderState, ReplayError, replay};
pub use states::{AfterFill, Draft, OverFill, Working};
