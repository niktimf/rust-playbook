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

mkdir -p src tests/integration_tests migrations

cat > Cargo.toml <<'TOML'
[package]
name = "orders"
version = "0.1.0"
edition = "2024"
publish = false

[dependencies]
axum = "0.8.9"
serde = { version = "1", features = ["derive"] }
sqlx = { version = "0.9.1", default-features = false, features = ["postgres", "runtime-tokio", "migrate", "macros"] }
thiserror = "2"
tokio = { version = "1.54", features = ["macros", "rt-multi-thread"] }

[dev-dependencies]
http-body-util = "0.1.5"
serde_json = "1"
tower = { version = "0.5.3", features = ["util"] }
TOML

cat > migrations/20261101000000_orders.sql <<'SQL'
CREATE TABLE orders (
    id BIGINT PRIMARY KEY,
    customer_email TEXT NOT NULL,
    total_cents BIGINT NOT NULL CHECK (total_cents >= 0)
);
SQL

cat > src/lib.rs <<'RUST'
//! Order lookup over HTTP, backed by PostgreSQL.

mod http;
mod orders;

pub use http::router;
pub use orders::{Order, Orders};
RUST

cat > src/orders.rs <<'RUST'
//! Orders stored in PostgreSQL.

use serde::Serialize;
use sqlx::PgPool;

/// One stored order.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, sqlx::FromRow)]
pub struct Order {
    pub id: i64,
    pub customer_email: String,
    pub total_cents: i64,
}

/// Reads orders from the database.
#[derive(Debug, Clone)]
pub struct Orders {
    pool: PgPool,
}

impl Orders {
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }

    /// The order with this id, if it exists.
    pub async fn find(&self, id: i64) -> Result<Option<Order>, sqlx::Error> {
        sqlx::query_as::<_, Order>(
            "SELECT id, customer_email, total_cents FROM orders WHERE id = $1",
        )
        .bind(id)
        .fetch_optional(&self.pool)
        .await
    }
}
RUST

cat > src/http.rs <<'RUST'
//! HTTP transport of the order lookup.

use axum::extract::{Path, State};
use axum::http::StatusCode;
use axum::response::{IntoResponse, Response};
use axum::routing::get;
use axum::{Json, Router};
use thiserror::Error;

use crate::orders::{Order, Orders};

/// Why a lookup did not return an order.
#[derive(Debug, Error)]
enum LookupError {
    #[error("order {0} not found")]
    NotFound(i64),
    #[error("database request failed")]
    Database(#[from] sqlx::Error),
}

impl IntoResponse for LookupError {
    fn into_response(self) -> Response {
        match self {
            Self::NotFound(_) => StatusCode::NOT_FOUND.into_response(),
            Self::Database(_) => StatusCode::INTERNAL_SERVER_ERROR.into_response(),
        }
    }
}

/// Routes of the service.
pub fn router(orders: Orders) -> Router {
    Router::new()
        .route("/orders/{id}", get(find_order))
        .with_state(orders)
}

async fn find_order(
    State(orders): State<Orders>,
    Path(id): Path<i64>,
) -> Result<Json<Order>, LookupError> {
    let order = orders.find(id).await?.ok_or(LookupError::NotFound(id))?;
    Ok(Json(order))
}
RUST

cat > tests/integration_tests/main.rs <<'RUST'
//! Integration tests of the order lookup against a real PostgreSQL
//! (`DATABASE_URL`); `#[sqlx::test]` gives every test its own database.

mod lookup;
RUST

cat > tests/integration_tests/lookup.rs <<'RUST'
use axum::body::Body;
use axum::http::{Request, StatusCode};
use http_body_util::BodyExt;
use orders::{Orders, router};
use sqlx::PgPool;
use tower::ServiceExt;

async fn get(pool: PgPool, uri: &str) -> (StatusCode, Vec<u8>) {
    let request = Request::get(uri).body(Body::empty()).unwrap();
    let response = router(Orders::new(pool)).oneshot(request).await.unwrap();
    let status = response.status();
    let body = response.into_body().collect().await.unwrap().to_bytes();
    (status, body.to_vec())
}

#[sqlx::test]
async fn a_stored_order_is_returned(pool: PgPool) {
    sqlx::query("INSERT INTO orders VALUES (7, 'ann@example.com', 1250)")
        .execute(&pool)
        .await
        .unwrap();

    let (status, body) = get(pool, "/orders/7").await;

    assert_eq!(status, StatusCode::OK);
    let order: serde_json::Value = serde_json::from_slice(&body).unwrap();
    assert_eq!(order["total_cents"], 1250);
}

#[sqlx::test]
async fn an_unknown_order_is_not_found(pool: PgPool) {
    let (status, _) = get(pool, "/orders/8").await;

    assert_eq!(status, StatusCode::NOT_FOUND);
}
RUST

cargo generate-lockfile --offline > /dev/null 2>&1 || true
