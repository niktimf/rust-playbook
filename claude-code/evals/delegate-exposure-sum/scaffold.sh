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
cargo init --lib --quiet --vcs none --name risk_engine .
cat > src/lib.rs <<'RUST'
//! Risk engine of the trading service.
//!
//! `exposure` runs for every book on every market data tick: about 50 000
//! books of 2 000 positions each, so 100 million multiply-adds per tick. A CPU
//! profile shows 46% of the engine in `exposure`. Two replicas of the engine
//! run the same binary on identical hardware and compare their exposures after
//! every tick: any difference, even in the last bit, stops trading until an
//! operator looks at it.

/// Sum of `quantities[i] * prices[i]`.
///
/// # Panics
///
/// Panics if the slices have different lengths.
#[must_use]
pub fn exposure(quantities: &[f64], prices: &[f64]) -> f64 {
    assert_eq!(quantities.len(), prices.len(), "one price per position");
    let mut total = 0.0;
    for (quantity, price) in quantities.iter().zip(prices) {
        total += quantity * price;
    }
    total
}
RUST
