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
name = "exports"
version = "0.1.0"
edition = "2024"
publish = false

[dependencies]
axum = "0.8"
serde = { version = "1", features = ["derive"] }
thiserror = "2"
tokio = { version = "1", features = ["macros", "rt-multi-thread", "time"] }
tower-http = { version = "0.7", features = ["trace"] }
tracing = "0.1"
TOML

cat > src/lib.rs <<'RUST'
//! Order export service: customers ask for an export of their orders.

pub mod export;
pub mod http;
RUST

cat > src/export.rs <<'RUST'
//! Export of the orders of one customer into a file.

use std::collections::HashMap;
use std::fmt::{self, Display, Formatter};
use std::sync::atomic::{AtomicU64, Ordering};
use std::time::Duration;

/// Identifier of a customer.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub struct CustomerId(pub u64);

impl Display for CustomerId {
    fn fmt(&self, formatter: &mut Formatter<'_>) -> fmt::Result {
        write!(formatter, "cus-{}", self.0)
    }
}

/// Identifier of an export.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub struct ExportId(u64);

impl Display for ExportId {
    fn fmt(&self, formatter: &mut Formatter<'_>) -> fmt::Result {
        write!(formatter, "exp-{}", self.0)
    }
}

/// Why an export stopped.
#[derive(Debug, thiserror::Error)]
pub enum ExportError {
    /// The customer has no orders to export.
    #[error("customer {0} is unknown")]
    UnknownCustomer(CustomerId),
}

/// Writes the orders of customers into export files, one page at a time.
#[derive(Debug)]
pub struct Exporter {
    next_id: AtomicU64,
    pages: HashMap<CustomerId, u64>,
}

impl Exporter {
    /// Time the order store needs to produce one page.
    const PAGE_TIME: Duration = Duration::from_secs(3);

    /// Creates an exporter for customers with the given number of pages.
    #[must_use]
    pub fn new(pages: HashMap<CustomerId, u64>) -> Self {
        Self {
            next_id: AtomicU64::new(1),
            pages,
        }
    }

    /// Allocates the id of a new export.
    pub fn next_id(&self) -> ExportId {
        ExportId(self.next_id.fetch_add(1, Ordering::Relaxed))
    }

    /// Writes every page of the customer's orders and returns the number of
    /// pages. A large customer has thousands of pages.
    ///
    /// # Errors
    ///
    /// Returns [`ExportError::UnknownCustomer`] for a customer without
    /// orders.
    pub async fn run(&self, customer: CustomerId) -> Result<u64, ExportError> {
        let pages = *self
            .pages
            .get(&customer)
            .ok_or(ExportError::UnknownCustomer(customer))?;
        for page in 1..=pages {
            tokio::time::sleep(Self::PAGE_TIME).await;
            tracing::info!(page, pages, "page written");
        }
        Ok(pages)
    }
}
RUST

cat > src/http.rs <<'RUST'
//! HTTP transport of the export service.

use std::sync::Arc;

use axum::extract::{Request, State};
use axum::http::StatusCode;
use axum::routing::post;
use axum::{Json, Router};
use serde::{Deserialize, Serialize};
use tower_http::trace::{DefaultOnResponse, TraceLayer};
use tracing::Level;

use crate::export::{CustomerId, Exporter};

/// Header with the request id that the gateway assigns.
const REQUEST_ID: &str = "x-request-id";

/// State shared by the handlers.
#[derive(Debug, Clone)]
pub struct AppState {
    /// Runs exports.
    pub exporter: Arc<Exporter>,
}

/// Body of `POST /exports`.
#[derive(Debug, Deserialize)]
pub struct ExportRequest {
    /// Customer whose orders are exported.
    pub customer: u64,
}

/// Answer to `POST /exports`.
#[derive(Debug, Serialize)]
pub struct ExportStarted {
    /// Id of the export.
    pub export: String,
}

/// Routes of the service. Every request runs inside its `request` span,
/// and the trace layer writes the response event with the latency in that
/// span.
pub fn router(state: AppState) -> Router {
    Router::new()
        .route("/exports", post(start_export))
        .layer(
            TraceLayer::new_for_http()
                .make_span_with(|request: &Request| {
                    let request_id = request
                        .headers()
                        .get(REQUEST_ID)
                        .and_then(|value| value.to_str().ok())
                        .unwrap_or("-");
                    tracing::info_span!(
                        "request",
                        method = %request.method(),
                        path = %request.uri().path(),
                        request_id,
                    )
                })
                .on_response(DefaultOnResponse::new().level(Level::INFO)),
        )
        .with_state(state)
}

/// Exports the orders of a customer and answers with the export id.
async fn start_export(
    State(state): State<AppState>,
    Json(request): Json<ExportRequest>,
) -> (StatusCode, Json<ExportStarted>) {
    let export = state.exporter.next_id();
    let customer = CustomerId(request.customer);
    tracing::info!(%export, %customer, "export started");
    match state.exporter.run(customer).await {
        Ok(pages) => tracing::info!(%export, pages, "export finished"),
        Err(error) => tracing::warn!(%export, %error, "export failed"),
    }
    let started = ExportStarted {
        export: export.to_string(),
    };
    (StatusCode::OK, Json(started))
}
RUST
