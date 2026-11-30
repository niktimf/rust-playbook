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

mkdir -p src tests

cat > Cargo.toml <<'TOML'
[package]
name = "stock"
version = "0.1.0"
edition = "2024"
publish = false
TOML

cat > src/lib.rs <<'RUST'
//! Warehouse stock: reservations, restocking and the low-stock report.

use std::collections::BTreeMap;
use std::fmt;
use std::num::NonZeroU32;

#[derive(Debug, Clone, PartialEq, Eq, PartialOrd, Ord)]
pub struct Sku(String);

impl Sku {
    pub fn new(code: &str) -> Self {
        Self(code.to_owned())
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Level {
    pub on_hand: u32,
    pub reserved: u32,
}

impl Level {
    pub const fn available(self) -> u32 {
        self.on_hand - self.reserved
    }
}

#[derive(Debug, PartialEq, Eq)]
pub enum StockError {
    UnknownSku(Sku),
    NotEnough { sku: Sku, available: u32 },
}

impl fmt::Display for StockError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::UnknownSku(sku) => write!(f, "unknown SKU {}", sku.0),
            Self::NotEnough { sku, available } => {
                write!(f, "only {available} of {} available", sku.0)
            }
        }
    }
}

impl std::error::Error for StockError {}

#[derive(Debug, Default)]
pub struct Stock {
    levels: BTreeMap<Sku, Level>,
}

impl Stock {
    pub fn level(&self, sku: &Sku) -> Option<Level> {
        self.levels.get(sku).copied()
    }

    /// Adds units to the shelf. An unknown SKU starts with no reservations.
    pub fn restock(&mut self, sku: Sku, units: NonZeroU32) {
        let level = self.levels.entry(sku).or_insert(Level {
            on_hand: 0,
            reserved: 0,
        });
        level.on_hand += units.get();
    }

    pub fn reserve(&mut self, sku: &Sku, units: NonZeroU32) -> Result<(), StockError> {
        let level = self
            .levels
            .get_mut(sku)
            .ok_or_else(|| StockError::UnknownSku(sku.clone()))?;
        if level.available() < units.get() {
            return Err(StockError::NotEnough {
                sku: sku.clone(),
                available: level.available(),
            });
        }
        level.reserved += units.get();
        Ok(())
    }

    /// SKUs whose available units are below `threshold`, in SKU order.
    pub fn low_stock_report(&self, threshold: u32) -> Vec<(Sku, u32)> {
        self.levels
            .iter()
            .filter(|(_, level)| level.available() < threshold)
            .map(|(sku, level)| (sku.clone(), level.available()))
            .collect()
    }
}
RUST

cat > tests/reservations.rs <<'RUST'
use std::num::NonZeroU32;

use stock::{Level, Sku, Stock, StockError};

fn units(count: u32) -> NonZeroU32 {
    NonZeroU32::new(count).unwrap_or(NonZeroU32::MIN)
}

#[test]
fn reserving_moves_units_out_of_available() {
    let mut stock = Stock::default();
    stock.restock(Sku::new("A-1"), units(5));

    stock.reserve(&Sku::new("A-1"), units(3)).unwrap();

    assert_eq!(
        stock.level(&Sku::new("A-1")),
        Some(Level {
            on_hand: 5,
            reserved: 3
        })
    );
}

#[test]
fn reserving_more_than_available_is_rejected() {
    let mut stock = Stock::default();
    stock.restock(Sku::new("A-1"), units(2));

    let result = stock.reserve(&Sku::new("A-1"), units(3));

    assert_eq!(
        result,
        Err(StockError::NotEnough {
            sku: Sku::new("A-1"),
            available: 2
        })
    );
}

#[test]
fn reserving_an_unknown_sku_is_rejected() {
    let mut stock = Stock::default();

    let result = stock.reserve(&Sku::new("B-9"), units(1));

    assert_eq!(result, Err(StockError::UnknownSku(Sku::new("B-9"))));
}
RUST

cargo generate-lockfile --offline > /dev/null 2>&1 || true
