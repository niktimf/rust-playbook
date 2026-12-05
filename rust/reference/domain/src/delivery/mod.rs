//! Delivery methods of a shop. Each method keeps its own price and transit
//! time in its own type; choosing a method calls only what they share.

mod method;
mod methods;
mod offer;

pub use method::{Cents, Delivery, Grams};
pub use methods::{Courier, Pickup, Post};
pub use offer::{Methods, Offer};
