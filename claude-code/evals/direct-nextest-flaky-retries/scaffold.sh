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

mkdir -p .github/workflows crates/pricing/src crates/exporter/src \
    crates/exporter/tests

cat > Cargo.toml <<'TOML'
[workspace]
members = ["crates/pricing", "crates/exporter"]
resolver = "3"

[workspace.package]
edition = "2024"
publish = false
TOML

cat > rust-toolchain.toml <<'TOML'
[toolchain]
channel = "1.100.0"
components = ["rustfmt", "clippy"]
TOML

cat > crates/pricing/Cargo.toml <<'TOML'
[package]
name = "pricing"
version = "0.1.0"
edition.workspace = true
publish.workspace = true
TOML

cat > crates/pricing/src/lib.rs <<'RUST'
//! Prices in minor currency units.

use std::fmt;
use std::str::FromStr;

/// An amount in cents.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
pub struct Cents(u64);

impl Cents {
    pub const fn new(value: u64) -> Self {
        Self(value)
    }

    pub const fn get(self) -> u64 {
        self.0
    }

    /// Applies a discount given in basis points, rounding down.
    ///
    /// ```
    /// use pricing::Cents;
    ///
    /// assert_eq!(Cents::new(1_000).discounted(2_500), Cents::new(750));
    /// ```
    pub const fn discounted(self, basis_points: u16) -> Self {
        const FULL: u64 = 10_000;
        let kept = FULL.saturating_sub(basis_points as u64);
        Self(self.0 * kept / FULL)
    }
}

#[derive(Debug, PartialEq, Eq)]
pub struct ParseCentsError;

impl fmt::Display for ParseCentsError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str("expected an amount like 12.34")
    }
}

impl std::error::Error for ParseCentsError {}

/// Parses `units.cents` with exactly two digits after the dot.
///
/// ```
/// use pricing::Cents;
///
/// assert_eq!("12.34".parse::<Cents>(), Ok(Cents::new(1_234)));
/// assert!("12.3".parse::<Cents>().is_err());
/// ```
impl FromStr for Cents {
    type Err = ParseCentsError;

    fn from_str(text: &str) -> Result<Self, Self::Err> {
        const CENTS_PER_UNIT: u64 = 100;
        const CENT_DIGITS: usize = 2;
        let (units, cents) = text.split_once('.').ok_or(ParseCentsError)?;
        if cents.len() != CENT_DIGITS {
            return Err(ParseCentsError);
        }
        let units: u64 = units.parse().map_err(|_| ParseCentsError)?;
        let cents: u64 = cents.parse().map_err(|_| ParseCentsError)?;
        Ok(Self(units * CENTS_PER_UNIT + cents))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn full_discount_gives_zero() {
        assert_eq!(Cents::new(999).discounted(10_000), Cents::new(0));
    }

    #[test]
    fn rejects_missing_dot() {
        assert_eq!("1234".parse::<Cents>(), Err(ParseCentsError));
    }
}
RUST

cat > crates/exporter/Cargo.toml <<'TOML'
[package]
name = "exporter"
version = "0.1.0"
edition.workspace = true
publish.workspace = true

[dependencies]
pricing = { path = "../pricing" }
TOML

cat > crates/exporter/src/lib.rs <<'RUST'
//! Exports settled orders for accounting.

use pricing::Cents;

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Order {
    pub id: u64,
    pub total: Cents,
}

/// Renders orders as CSV with a header line.
///
/// ```
/// use exporter::{to_csv, Order};
/// use pricing::Cents;
///
/// let orders = [Order { id: 7, total: Cents::new(1_250) }];
/// assert_eq!(to_csv(&orders), "id,total_cents\n7,1250\n");
/// ```
pub fn to_csv(orders: &[Order]) -> String {
    const HEADER: &str = "id,total_cents\n";
    orders
        .iter()
        .map(|order| format!("{},{}\n", order.id, order.total.get()))
        .fold(HEADER.to_owned(), |csv, line| csv + &line)
}

/// Sums the totals of a journal of orders.
pub fn journal_total(orders: impl IntoIterator<Item = Order>) -> Cents {
    Cents::new(orders.into_iter().map(|order| order.total.get()).sum())
}
RUST

cat > crates/exporter/tests/csv.rs <<'RUST'
use exporter::{Order, to_csv};
use pricing::Cents;

#[test]
fn empty_export_has_only_the_header() {
    assert_eq!(to_csv(&[]), "id,total_cents\n");
}

#[test]
fn each_order_is_one_line() {
    let orders = [
        Order {
            id: 1,
            total: Cents::new(100),
        },
        Order {
            id: 2,
            total: Cents::new(250),
        },
    ];
    assert_eq!(to_csv(&orders), "id,total_cents\n1,100\n2,250\n");
}
RUST

cat > crates/exporter/tests/journal_replay.rs <<'RUST'
//! Replays a full synthetic month of orders: several seconds in a debug build.

use exporter::{Order, journal_total};
use pricing::Cents;

const ORDERS_PER_MONTH: u64 = 400_000_000;

#[test]
fn month_total_matches_the_closed_form() {
    let orders = (1..=ORDERS_PER_MONTH).map(|id| Order {
        id,
        total: Cents::new(1),
    });
    assert_eq!(journal_total(orders), Cents::new(ORDERS_PER_MONTH));
}
RUST

cat > .github/workflows/ci.yml <<'YAML'
name: ci

on:
  push:
    branches: [main]
  pull_request:

jobs:
  check:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: dtolnay/rust-toolchain@1.100.0
        with:
          components: rustfmt, clippy
      - run: cargo fmt --all --check
      - run: cargo clippy --workspace --all-targets --locked -- -D warnings
      - uses: taiki-e/install-action@v2
        with:
          tool: cargo-nextest
      - run: cargo nextest run --workspace --locked --profile ci
      - run: cargo test --workspace --doc --locked
YAML

mkdir -p .config
cat > .config/nextest.toml <<'TOML'
[profile.ci]
fail-fast = false
slow-timeout = { period = "60s", terminate-after = 3 }
TOML

cat > crates/exporter/tests/upstream.rs <<'RUST'
//! Talks to the partner's sandbox API, which drops a connection now and then.

use std::io::{Read, Write};
use std::net::TcpStream;
use std::time::Duration;

const SANDBOX: &str = "sandbox.partner.example:443";
const TIMEOUT: Duration = Duration::from_secs(5);

fn round_trip(request: &[u8]) -> std::io::Result<Vec<u8>> {
    let mut stream = TcpStream::connect(SANDBOX)?;
    stream.set_read_timeout(Some(TIMEOUT))?;
    stream.write_all(request)?;
    let mut reply = Vec::new();
    stream.read_to_end(&mut reply)?;
    Ok(reply)
}

#[test]
fn sandbox_accepts_an_export() {
    let reply = round_trip(b"EXPORT 7,1250\n").unwrap();
    assert!(reply.starts_with(b"OK"));
}

#[test]
fn sandbox_rejects_a_malformed_export() {
    let reply = round_trip(b"EXPORT x\n").unwrap();
    assert!(reply.starts_with(b"ERR"));
}
RUST

cargo generate-lockfile --offline > /dev/null 2>&1 || true
