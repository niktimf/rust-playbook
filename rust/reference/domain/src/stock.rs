//! Shipping decision built from iterators over behaviour of the domain types.

use std::collections::BTreeMap;

use thiserror::Error;

use crate::sku::Sku;

#[derive(Debug)]
pub struct OrderLine {
    sku: Sku,
    quantity: u64,
}

impl OrderLine {
    #[must_use]
    pub const fn new(sku: Sku, quantity: u64) -> Self {
        Self { sku, quantity }
    }
}

struct Availability<'a> {
    line: &'a OrderLine,
    available: u64,
}

impl Availability<'_> {
    const fn is_short(&self) -> bool {
        self.available < self.line.quantity
    }
}

/// The order cannot be checked against the stock.
#[derive(Debug, Eq, Error, PartialEq)]
pub enum CheckError {
    #[error("unknown SKU {0}")]
    UnknownSku(Sku),
    #[error("order total is too large")]
    TotalOverflow,
}

#[derive(Debug)]
pub struct Stock(BTreeMap<Sku, u64>);

impl Stock {
    #[must_use]
    pub const fn new(levels: BTreeMap<Sku, u64>) -> Self {
        Self(levels)
    }

    fn availability<'a>(
        &self,
        line: &'a OrderLine,
    ) -> Result<Availability<'a>, CheckError> {
        let Some(&available) = self.0.get(&line.sku) else {
            let sku = line.sku.clone();
            return Err(CheckError::UnknownSku(sku));
        };
        Ok(Availability { line, available })
    }
}

#[derive(Debug, Eq, PartialEq)]
pub struct Summary {
    pub total: u64,
    pub short: Vec<Sku>,
}

#[derive(Debug)]
pub struct Order(Vec<OrderLine>);

impl FromIterator<OrderLine> for Order {
    fn from_iter<I: IntoIterator<Item = OrderLine>>(lines: I) -> Self {
        let lines = lines.into_iter().collect();
        Self(lines)
    }
}

impl Order {
    /// Checks the order against the stock.
    ///
    /// # Errors
    ///
    /// Returns [`CheckError::UnknownSku`] for the first SKU that the stock
    /// does not list.
    pub fn check(&self, stock: &Stock) -> Result<Summary, CheckError> {
        let lines = self
            .0
            .iter()
            .map(|line| stock.availability(line))
            .collect::<Result<Vec<_>, _>>()?;
        let total = lines
            .iter()
            .try_fold(0_u64, |total, availability| {
                total.checked_add(availability.line.quantity)
            })
            .ok_or(CheckError::TotalOverflow)?;
        let short = lines
            .iter()
            .filter(|availability| availability.is_short())
            .map(|availability| availability.line.sku.clone())
            .collect();
        Ok(Summary { total, short })
    }
}
