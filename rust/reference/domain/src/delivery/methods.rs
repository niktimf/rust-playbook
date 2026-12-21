//! The delivery methods a shop offers, each with its own rule.

use std::time::Duration;

use super::method::{Cents, Grams, Method};

/// A courier charges for every started kilogram and arrives the next day.
#[derive(Debug)]
pub struct Courier {
    per_kilogram: Cents,
}

impl Courier {
    /// Set by the example shop: the courier delivers the next day.
    const TRANSIT: Duration = Duration::from_hours(24);

    #[must_use]
    pub const fn new(per_kilogram: Cents) -> Self {
        Self { per_kilogram }
    }
}

impl Method for Courier {
    fn price(&self, parcel: Grams) -> Option<Cents> {
        self.per_kilogram.checked_mul(parcel.started_kilograms())
    }

    fn transit(&self) -> Duration {
        Self::TRANSIT
    }
}

/// A pickup point takes a parcel of any weight for one price.
#[derive(Debug)]
pub struct Pickup {
    price: Cents,
}

impl Pickup {
    /// Set by the example shop: the pickup point gets a parcel in three days.
    const TRANSIT: Duration = Duration::from_hours(72);

    #[must_use]
    pub const fn new(price: Cents) -> Self {
        Self { price }
    }
}

impl Method for Pickup {
    fn price(&self, _parcel: Grams) -> Option<Cents> {
        Some(self.price)
    }

    fn transit(&self) -> Duration {
        Self::TRANSIT
    }
}

/// The post takes a parcel up to its weight limit for one price.
#[derive(Debug)]
pub struct Post {
    price: Cents,
    limit: Grams,
}

impl Post {
    /// Set by the example shop: the post delivers in five days.
    const TRANSIT: Duration = Duration::from_hours(120);

    #[must_use]
    pub const fn new(price: Cents, limit: Grams) -> Self {
        Self { price, limit }
    }
}

impl Method for Post {
    fn price(&self, parcel: Grams) -> Option<Cents> {
        (parcel <= self.limit).then_some(self.price)
    }

    fn transit(&self) -> Duration {
        Self::TRANSIT
    }
}
