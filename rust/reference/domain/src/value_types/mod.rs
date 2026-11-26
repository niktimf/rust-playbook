//! Value types of the domain, grouped by what they describe. The items are
//! re-exported here, so callers use `value_types::Name`.

mod config;
mod percentage;
mod price;
mod secret;
mod tags;
mod user;

pub use config::{ConfigPath, ListenPort, WorkerCount, ZeroWorkers};
pub use percentage::{Percentage, PercentageError};
pub use price::{Price, PriceError};
pub use secret::SecretToken;
pub use tags::{DuplicateTag, UniqueTags};
pub use user::{UserId, UserIdError, Username, UsernameError};
