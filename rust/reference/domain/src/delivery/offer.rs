//! Choosing among the delivery methods of a shop.

use std::time::Duration;

use super::method::{Cents, Delivery, Grams};

/// What a delivery method offers for one parcel.
#[derive(Debug, Eq, PartialEq)]
pub struct Offer {
    pub price: Cents,
    pub transit: Duration,
}

impl Offer {
    fn of(method: &dyn Delivery, parcel: Grams) -> Option<Self> {
        let price = method.price(parcel)?;
        Some(Self {
            price,
            transit: method.transit(),
        })
    }
}

/// The delivery methods a shop offers. It knows no method by name: it only
/// asks each one for its price and transit time.
#[derive(Debug)]
pub struct Methods(Vec<Box<dyn Delivery>>);

impl Methods {
    #[must_use]
    pub fn new(methods: Vec<Box<dyn Delivery>>) -> Self {
        Self(methods)
    }

    /// The cheapest offer for a parcel of this weight; `None` when no
    /// method takes it.
    #[must_use]
    pub fn cheapest(&self, parcel: Grams) -> Option<Offer> {
        self.0
            .iter()
            .filter_map(|method| Offer::of(method.as_ref(), parcel))
            .min_by_key(|offer| offer.price)
    }
}
