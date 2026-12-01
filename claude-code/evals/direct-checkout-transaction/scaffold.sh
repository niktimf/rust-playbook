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
reqwest = { version = "0.13", default-features = false, features = ["json", "rustls"] }
serde = { version = "1", features = ["derive"] }
sqlx = { version = "0.8.6", default-features = false, features = ["postgres", "runtime-tokio", "migrate"] }
thiserror = "2"
tokio = { version = "1.54", features = ["macros", "rt-multi-thread"] }
TOML

cat > migrations/20261101000000_orders.sql <<'SQL'
CREATE TABLE orders (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    total_cents BIGINT NOT NULL CHECK (total_cents > 0),
    status TEXT NOT NULL DEFAULT 'new'
        CHECK (status IN ('new', 'paying', 'paid', 'failed')),
    charge_id TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
SQL

cat > src/lib.rs <<'RUST'
//! Shop backend: orders in PostgreSQL, payments through an external
//! provider.

pub mod checkout;
pub mod orders;
pub mod payments;
RUST

cat > src/orders.rs <<'RUST'
//! Orders as stored in the `orders` table.

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct OrderId(pub i64);
RUST

cat > src/payments.rs <<'RUST'
//! Client of the payment provider.

use serde::{Deserialize, Serialize};

use crate::orders::OrderId;

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ChargeId(pub String);

#[derive(Debug, thiserror::Error)]
pub enum PaymentError {
    #[error("the payment was declined")]
    Declined,
    #[error("the payment provider is unavailable")]
    Unavailable(#[source] reqwest::Error),
}

#[derive(Serialize)]
struct ChargeRequest<'a> {
    reference: &'a str,
    amount_cents: i64,
}

#[derive(Deserialize)]
struct ChargeResponse {
    id: String,
    status: String,
}

/// The provider answers within 30 seconds. A timeout or a lost answer
/// leaves the charge unknown; a retry with the same idempotency key never
/// charges twice.
pub struct PaymentClient {
    http: reqwest::Client,
    base_url: String,
}

impl PaymentClient {
    pub const fn new(http: reqwest::Client, base_url: String) -> Self {
        Self { http, base_url }
    }

    /// Charges `amount_cents` for `order`. Requests with the same
    /// `idempotency_key` are charged at most once by the provider.
    pub async fn charge(
        &self,
        order: OrderId,
        amount_cents: i64,
        idempotency_key: &str,
    ) -> Result<ChargeId, PaymentError> {
        let reference = order.0.to_string();
        let request = ChargeRequest { reference: &reference, amount_cents };
        let response = self
            .http
            .post(format!("{}/charges", self.base_url))
            .header("Idempotency-Key", idempotency_key)
            .json(&request)
            .send()
            .await
            .map_err(PaymentError::Unavailable)?;
        let charge: ChargeResponse =
            response.json().await.map_err(PaymentError::Unavailable)?;
        if charge.status == "declined" {
            return Err(PaymentError::Declined);
        }
        Ok(ChargeId(charge.id))
    }
}
RUST

cat > src/checkout.rs <<'RUST'
//! Checkout: charge an order once and record the outcome.

use sqlx::PgPool;

use crate::orders::OrderId;
use crate::payments::PaymentClient;

pub async fn checkout(
    pool: &PgPool,
    payments: &PaymentClient,
    order: OrderId,
) -> Result<(), CheckoutError> {
    todo!()
}
RUST
