//! Shipping decision built from iterators over behaviour of the domain types.

use std::collections::BTreeMap;
use std::error::Error;
use std::fmt::{self, Display, Formatter};

#[derive(Clone, Debug, Eq, Ord, PartialEq, PartialOrd)]
pub struct Sku(String);

impl From<&str> for Sku {
    fn from(value: &str) -> Self {
        Self(value.to_owned())
    }
}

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
    ) -> Result<Availability<'a>, UnknownSku> {
        self.0
            .get(&line.sku)
            .map(|&available| Availability { line, available })
            .ok_or_else(|| UnknownSku(line.sku.clone()))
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

#[derive(Debug, Eq, PartialEq)]
pub struct Summary {
    pub total: u64,
    pub short: Vec<Sku>,
}

#[derive(Debug)]
pub struct Order(Vec<OrderLine>);

impl FromIterator<OrderLine> for Order {
    fn from_iter<I: IntoIterator<Item = OrderLine>>(lines: I) -> Self {
        Self(lines.into_iter().collect())
    }
}

impl Order {
    /// Checks the order against the stock.
    ///
    /// # Errors
    ///
    /// Returns [`UnknownSku`] for the first SKU that the stock does not list.
    pub fn check(&self, stock: &Stock) -> Result<Summary, UnknownSku> {
        let lines = self
            .0
            .iter()
            .map(|line| stock.availability(line))
            .collect::<Result<Vec<_>, _>>()?;
        let total = lines.iter().map(|a| a.line.quantity).sum();
        let short = lines
            .iter()
            .filter(|a| a.is_short())
            .map(|a| a.line.sku.clone())
            .collect();
        Ok(Summary { total, short })
    }
}

#[derive(Debug, Eq, PartialEq)]
pub struct UnknownSku(pub Sku);

impl Display for UnknownSku {
    fn fmt(&self, formatter: &mut Formatter<'_>) -> fmt::Result {
        write!(formatter, "unknown SKU {}", self.0.0)
    }
}

impl Error for UnknownSku {}
