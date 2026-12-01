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

mkdir -p src migrations docs

cat > Cargo.toml <<'TOML'
[package]
name = "inventory"
version = "0.1.0"
edition = "2024"
publish = false

[dependencies]
sqlx = { version = "0.8.6", default-features = false, features = ["postgres", "runtime-tokio", "migrate"] }
thiserror = "2"
tokio = { version = "1.54", features = ["macros", "rt-multi-thread"] }
TOML

cat > src/lib.rs <<'RUST'
//! Inventory service: stock counts and purchase orders in PostgreSQL.

pub mod repository;
RUST

cat > src/repository.rs <<'RUST'
//! Storage of the inventory service.
RUST

cat > docs/INVENTORY.md <<'MD'
# Inventory

Products have a unique SKU and a name.

Stock is counted per product and storage bin. A bin is optional: stock
without a bin lies on the main floor of the warehouse. `set_stock(sku,
bin, quantity)` records the counted quantity of a product in a bin, or on
the floor when there is no bin; the first count creates the record, a
later count of the same product in the same place replaces it.

A purchase order to a supplier has the supplier name, the moment it was
placed and its lines. A line has a product, a quantity and a unit price in
the currency of the order (an ISO 4217 code). Bulk items are priced in
fractions of a cent.

The warehouse screen shows the lines of one purchase order at a time.
MD
