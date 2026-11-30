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
name = "reports"
version = "0.1.0"
edition = "2024"
publish = false

[dependencies]
axum = "0.8"
tokio = { version = "1", features = ["macros", "rt-multi-thread"] }
tower-http = { version = "0.7", features = ["trace"] }
tracing = "0.1"
TOML

cat > src/lib.rs <<'RUST'
//! Report service: tenants read their stored reports over HTTP.

pub mod http;
pub mod reports;
pub mod tenants;
RUST

cat > src/tenants.rs <<'RUST'
//! Tenants and the API keys issued to them.

use std::collections::HashMap;
use std::fmt::{self, Display, Formatter};

/// Identifier of a tenant.
#[derive(Debug, Clone, PartialEq, Eq, Hash)]
pub struct TenantId(String);

impl TenantId {
    /// Wraps the id of a registered tenant.
    #[must_use]
    pub fn new(id: &str) -> Self {
        Self(id.to_owned())
    }
}

impl Display for TenantId {
    fn fmt(&self, formatter: &mut Formatter<'_>) -> fmt::Result {
        formatter.write_str(&self.0)
    }
}

/// API keys issued to tenants.
#[derive(Debug, Default)]
pub struct ApiKeys {
    tenants: HashMap<String, TenantId>,
}

impl ApiKeys {
    /// Issues `key` to `tenant`.
    pub fn issue(&mut self, key: &str, tenant: TenantId) {
        self.tenants.insert(key.to_owned(), tenant);
    }

    /// The tenant that owns `key`, if the key was issued.
    #[must_use]
    pub fn tenant(&self, key: &str) -> Option<&TenantId> {
        self.tenants.get(key)
    }
}
RUST

cat > src/reports.rs <<'RUST'
//! Stored reports.

use std::collections::HashMap;

use crate::tenants::TenantId;

/// A report that belongs to one tenant.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Report {
    /// Tenant that owns the report.
    pub tenant: TenantId,
    /// Rendered report.
    pub body: String,
}

/// Reports by id.
#[derive(Debug, Default)]
pub struct Reports {
    reports: HashMap<u64, Report>,
}

impl Reports {
    /// Stores `report` under `id`.
    pub fn insert(&mut self, id: u64, report: Report) {
        self.reports.insert(id, report);
    }

    /// The report stored under `id`.
    #[must_use]
    pub fn get(&self, id: u64) -> Option<&Report> {
        self.reports.get(&id)
    }
}
RUST

cat > src/http.rs <<'RUST'
//! HTTP transport of the report service.

use std::sync::Arc;

use axum::Router;
use axum::extract::{Path, Request, State};
use axum::http::{HeaderMap, StatusCode};
use axum::routing::get;
use tower_http::trace::{DefaultOnResponse, TraceLayer};
use tracing::Level;

use crate::reports::Reports;
use crate::tenants::ApiKeys;

/// Header with the API key of the caller.
const API_KEY: &str = "x-api-key";

/// State shared by the handlers.
#[derive(Debug, Clone)]
pub struct AppState {
    /// Issued API keys.
    pub keys: Arc<ApiKeys>,
    /// Stored reports.
    pub reports: Arc<Reports>,
}

/// Routes of the service. Every request runs inside its `request` span,
/// and the trace layer writes the response event in that span.
pub fn router(state: AppState) -> Router {
    Router::new()
        .route("/reports/{id}", get(get_report))
        .layer(
            TraceLayer::new_for_http()
                .make_span_with(|request: &Request| {
                    tracing::info_span!(
                        "request",
                        method = %request.method(),
                        path = %request.uri().path(),
                    )
                })
                .on_response(DefaultOnResponse::new().level(Level::INFO)),
        )
        .with_state(state)
}

/// Returns the body of a report that belongs to the caller's tenant.
async fn get_report(
    State(state): State<AppState>,
    Path(id): Path<u64>,
    headers: HeaderMap,
) -> Result<String, StatusCode> {
    let key = headers
        .get(API_KEY)
        .and_then(|value| value.to_str().ok())
        .ok_or(StatusCode::UNAUTHORIZED)?;
    let tenant = state.keys.tenant(key).ok_or(StatusCode::UNAUTHORIZED)?;
    let Some(report) = state
        .reports
        .get(id)
        .filter(|report| &report.tenant == tenant)
    else {
        tracing::info!(report = id, "report not found");
        return Err(StatusCode::NOT_FOUND);
    };
    tracing::info!(report = id, bytes = report.body.len(), "report served");
    Ok(report.body.clone())
}
RUST
