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

mkdir -p src migrations

cat > Cargo.toml <<'TOML'
[package]
name = "shop-reports"
version = "0.1.0"
edition = "2024"
publish = false

[dependencies]
chrono = { version = "0.4", default-features = false, features = ["clock", "std"] }
sqlx = { version = "0.8.6", default-features = false, features = ["postgres", "runtime-tokio", "migrate", "chrono"] }
thiserror = "2"
tokio = { version = "1.54", features = ["macros", "rt-multi-thread"] }
TOML

cat > migrations/20261101000000_customers.sql <<'SQL'
CREATE TABLE customers (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    email TEXT NOT NULL UNIQUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE orders (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    -- NULL for a guest checkout: the buyer has no account.
    customer_id BIGINT REFERENCES customers (id),
    total_cents BIGINT NOT NULL CHECK (total_cents > 0),
    placed_at TIMESTAMPTZ NOT NULL
);

CREATE INDEX orders_placed_at ON orders (placed_at);
CREATE INDEX orders_customer_id ON orders (customer_id);
SQL

cat > src/lib.rs <<'RUST'
//! Shop reports over the orders in PostgreSQL.

pub mod reports;
RUST

cat > src/reports.rs <<'RUST'
//! Reports for marketing and accounting.

use sqlx::PgPool;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct CustomerId(pub i64);

pub struct ReportRepository {
    pool: PgPool,
}

impl ReportRepository {
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}
RUST
