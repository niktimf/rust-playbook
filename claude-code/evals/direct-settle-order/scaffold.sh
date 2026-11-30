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
name = "shop"
version = "0.1.0"
edition = "2024"
publish = false

[dependencies]
rust_decimal = "1.39"
serde = { version = "1", features = ["derive"] }
sqlx = { version = "0.8.6", default-features = false, features = ["derive", "postgres", "runtime-tokio", "migrate", "rust_decimal", "time"] }
time = "0.3.45"
TOML

cat > migrations/20261101000000_orders.sql <<'SQL'
CREATE TABLE orders (
    id BIGSERIAL PRIMARY KEY,
    customer_id BIGINT NOT NULL,
    currency TEXT NOT NULL,
    coupon TEXT,
    paid_at TIMESTAMPTZ
);

CREATE TABLE order_lines (
    order_id BIGINT NOT NULL REFERENCES orders (id),
    sku TEXT NOT NULL,
    price NUMERIC(12, 2) NOT NULL,
    qty INTEGER NOT NULL CHECK (qty > 0),
    reserved INTEGER NOT NULL DEFAULT 0,
    PRIMARY KEY (order_id, sku)
);

CREATE TABLE stock (
    sku TEXT PRIMARY KEY,
    on_hand INTEGER NOT NULL,
    reserved INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE invoices (
    number TEXT PRIMARY KEY,
    order_id BIGINT NOT NULL REFERENCES orders (id),
    customer_id BIGINT NOT NULL,
    total NUMERIC(12, 2) NOT NULL,
    status TEXT NOT NULL
);
SQL

cat > src/lib.rs <<'RUST'
//! Order settlement service of the shop backend.

pub mod orders;
RUST

cat > src/orders.rs <<'RUST'
//! Order operations called by the HTTP layer.

use std::fmt;

use rust_decimal::Decimal;
use serde::{Deserialize, Serialize};
use sqlx::PgPool;
use time::OffsetDateTime;

#[derive(Debug)]
pub enum OrderError {
    NotFound,
    Database(sqlx::Error),
}

impl fmt::Display for OrderError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::NotFound => f.write_str("order not found"),
            Self::Database(_) => f.write_str("database request failed"),
        }
    }
}

impl std::error::Error for OrderError {
    fn source(&self) -> Option<&(dyn std::error::Error + 'static)> {
        match self {
            Self::NotFound => None,
            Self::Database(error) => Some(error),
        }
    }
}

impl From<sqlx::Error> for OrderError {
    fn from(error: sqlx::Error) -> Self {
        Self::Database(error)
    }
}

#[derive(Debug, sqlx::FromRow)]
pub struct OrderRow {
    pub id: i64,
    pub customer_id: i64,
    pub currency: String,
    pub coupon: Option<String>,
    pub paid_at: Option<OffsetDateTime>,
}

#[derive(Debug, sqlx::FromRow)]
pub struct LineRow {
    pub sku: String,
    pub price: Decimal,
    pub qty: i32,
    pub reserved: i32,
}

#[derive(Debug, Serialize)]
pub struct OrderView {
    pub id: i64,
    pub currency: String,
    pub paid: bool,
}

#[derive(Debug, Deserialize)]
pub struct SettleRequest {
    pub force: bool,
    pub operator: String,
    pub loyalty_level: Option<u8>,
}

#[derive(Debug, Serialize)]
pub struct SettleResponse {
    pub invoice: String,
    pub total: String,
    pub message: String,
}

pub async fn get_order(pool: &PgPool, order_id: i64) -> Result<OrderView, OrderError> {
    let order = sqlx::query_as::<_, OrderRow>(
        "SELECT id, customer_id, currency, coupon, paid_at FROM orders WHERE id = $1",
    )
    .bind(order_id)
    .fetch_optional(pool)
    .await?
    .ok_or(OrderError::NotFound)?;
    Ok(OrderView {
        id: order.id,
        currency: order.currency,
        paid: order.paid_at.is_some(),
    })
}
RUST

cargo generate-lockfile --offline > /dev/null 2>&1 || true
