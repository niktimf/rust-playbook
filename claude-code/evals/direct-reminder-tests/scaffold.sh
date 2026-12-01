#!/usr/bin/env bash
# Eval runs get an isolated HOME, where rustup finds no toolchain. Link the
# user's real rustup and cargo homes into it.
set -euo pipefail
# macOS has no getent; getpwuid in perl reads the user database on Linux
# and macOS alike.
real_home=$(perl -e 'print +(getpwuid $<)[7]')
for dir in .rustup .cargo; do
    [ -e "$HOME/$dir" ] || ln -s "$real_home/$dir" "$HOME/$dir"
done

mkdir -p src

cat > Cargo.toml <<'TOML'
[package]
name = "reminders"
version = "0.1.0"
edition = "2024"
publish = false

[dependencies]
chrono = "0.4"
TOML

cat > src/lib.rs <<'RUST'
//! Marketing emails of the shop.

pub mod remind;
RUST

cat > src/remind.rs <<'RUST'
//! Which customers get the "we miss you" email for a month.

use std::collections::BTreeSet;

use chrono::{DateTime, Months, NaiveDate, TimeZone, Utc};

/// Number of a customer.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub struct CustomerId(u64);

impl From<u64> for CustomerId {
    fn from(raw: u64) -> Self {
        Self(raw)
    }
}

/// Whether the customer accepts marketing email.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Marketing {
    Allowed,
    OptedOut,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Customer {
    pub id: CustomerId,
    pub marketing: Marketing,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum OrderStatus {
    Placed,
    Shipped,
    Cancelled,
}

/// An order of the shop. A guest order has no customer.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Order {
    pub customer: Option<CustomerId>,
    pub placed_at: DateTime<Utc>,
    pub status: OrderStatus,
}

/// A calendar month in UTC: from its first instant up to, but not
/// including, the first instant of the next month.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Month {
    start: DateTime<Utc>,
    end: DateTime<Utc>,
}

impl Month {
    /// `None` for a month number outside `1..=12` or a year that chrono
    /// cannot represent.
    #[must_use]
    pub fn new(year: i32, month: u32) -> Option<Self> {
        let first = NaiveDate::from_ymd_opt(year, month, 1)?;
        let next = first.checked_add_months(Months::new(1))?;
        let start = Utc.from_utc_datetime(&first.and_hms_opt(0, 0, 0)?);
        let end = Utc.from_utc_datetime(&next.and_hms_opt(0, 0, 0)?);
        Some(Self { start, end })
    }

    #[must_use]
    pub const fn start(self) -> DateTime<Utc> {
        self.start
    }

    #[must_use]
    pub const fn end(self) -> DateTime<Utc> {
        self.end
    }

    fn contains(self, at: DateTime<Utc>) -> bool {
        self.start <= at && at < self.end
    }
}

/// Customers to remind for `month`, ordered by id.
///
/// A customer is reminded when both hold:
/// - they allow marketing email;
/// - they placed no order during `month`. A cancelled order does not
///   count; a guest order belongs to no customer.
#[must_use]
pub fn customers_to_remind(
    customers: &[Customer],
    orders: &[Order],
    month: Month,
) -> Vec<CustomerId> {
    let active: BTreeSet<CustomerId> = orders
        .iter()
        .filter(|order| order.status != OrderStatus::Cancelled)
        .filter(|order| month.contains(order.placed_at))
        .filter_map(|order| order.customer)
        .collect();
    customers
        .iter()
        .filter(|customer| customer.marketing == Marketing::Allowed)
        .map(|customer| customer.id)
        .filter(|id| !active.contains(id))
        .collect::<BTreeSet<_>>()
        .into_iter()
        .collect()
}
RUST

cargo generate-lockfile --offline >/dev/null 2>&1 || true
