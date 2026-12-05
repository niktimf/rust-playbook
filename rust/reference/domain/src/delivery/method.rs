//! What every delivery method answers, and the units it answers in.

use std::fmt::Debug;
use std::time::Duration;

/// Weight of a parcel.
#[derive(Clone, Copy, Debug, Eq, Ord, PartialEq, PartialOrd)]
pub struct Grams(u32);

impl Grams {
    const PER_KILOGRAM: u32 = 1_000;

    #[must_use]
    pub const fn new(grams: u32) -> Self {
        Self(grams)
    }

    /// Kilograms a price per kilogram counts: 1 g to 1000 g is one.
    pub(crate) const fn started_kilograms(self) -> u32 {
        self.0.div_ceil(Self::PER_KILOGRAM)
    }
}

/// A price in cents.
#[derive(Clone, Copy, Debug, Eq, Ord, PartialEq, PartialOrd)]
pub struct Cents(u64);

impl Cents {
    #[must_use]
    pub const fn new(cents: u64) -> Self {
        Self(cents)
    }

    /// The price of `count` units at this price each; `None` on overflow.
    pub(crate) fn checked_mul(self, count: u32) -> Option<Self> {
        self.0.checked_mul(u64::from(count)).map(Self)
    }
}

/// A way to send a parcel. The rule of each method lives in its own type,
/// and the code that picks a method calls only these two.
pub trait Delivery: Debug {
    /// The price of sending a parcel of this weight, or `None` when the
    /// method does not take it.
    fn price(&self, parcel: Grams) -> Option<Cents>;

    /// How long a parcel travels.
    fn transit(&self) -> Duration;
}
