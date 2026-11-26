//! Advanced type-level techniques of the domain, one module per technique.
//! The items are re-exported here, so callers use `advanced::Name`.

mod checks;
mod events;
mod id;

pub use checks::{
    Check, Contains, HCons, HListLength, HNil, Here, IncomingOrder, Limits,
    NonZeroQuantity, Rejection, RiskLimit, RunChecks, There, Valid, book, lots,
};
pub use events::{
    AfterFill, Apply, Draft, Filled, OrderEvent, OrderState, OverFill,
    ReplayError, Submitted, Working, replay,
};
pub use id::Id;
