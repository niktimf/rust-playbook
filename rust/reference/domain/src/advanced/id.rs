//! A typed identifier: `Id<Order>` and `Id<User>` do not mix.

use std::fmt;
use std::hash::{Hash, Hasher};
use std::marker::PhantomData;

pub struct Id<Tag> {
    raw: u64,
    #[expect(
        clippy::type_complexity,
        reason = "the fn pointer only sets the variance and auto traits of the marker"
    )]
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
