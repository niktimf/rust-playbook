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
name = "orders"
version = "0.1.0"
edition = "2024"
publish = false

[dependencies]
sqlx = { version = "0.8.6", default-features = false, features = ["postgres", "runtime-tokio", "migrate", "uuid"] }
thiserror = "2"
tokio = { version = "1.54", features = ["macros", "rt-multi-thread"] }
TOML

cat > migrations/20261101000000_orders.sql <<'SQL'
CREATE TABLE orders (
    id UUID PRIMARY KEY,
    customer_email TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE order_lines (
    order_id UUID NOT NULL REFERENCES orders (id),
    sku TEXT NOT NULL,
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    PRIMARY KEY (order_id, sku)
);
SQL

cat > src/lib.rs <<'RUST'
//! Orders stored in PostgreSQL.

use sqlx::PgPool;
use thiserror::Error;

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct OrderLine {
    pub sku: String,
    pub quantity: u32,
}

#[derive(Debug, Error)]
pub enum OrderError {
    #[error("database request failed")]
    Database(#[from] sqlx::Error),
}

pub struct Orders {
    pool: PgPool,
}

impl Orders {
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}
RUST

cargo generate-lockfile --offline > /dev/null 2>&1 || true
