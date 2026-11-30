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
name = "orders"
version = "0.1.0"
edition = "2024"
publish = false

[dependencies]
axum = "0.8"
tokio = { version = "1", features = ["macros", "rt-multi-thread"] }
tower-http = { version = "0.7", features = ["trace"] }
tracing = "0.1"
tracing-subscriber = { version = "0.3", features = ["env-filter"] }
TOML

cat > src/lib.rs <<'RUST'
//! Order service.

pub mod http;
pub mod telemetry;
RUST

cat > src/telemetry.rs <<'RUST'
//! The global `tracing` subscriber of the service.

use tracing_subscriber::EnvFilter;
use tracing_subscriber::filter::LevelFilter;

/// Installs the subscriber once per process. `RUST_LOG` overrides the
/// `info` level; production does not set it.
pub fn init() {
    tracing_subscriber::fmt()
        .with_env_filter(
            EnvFilter::builder()
                .with_default_directive(LevelFilter::INFO.into())
                .from_env_lossy(),
        )
        .init();
}
RUST

cat > src/http.rs <<'RUST'
//! HTTP transport of the order service.

use axum::Router;
use axum::extract::Path;
use axum::http::StatusCode;
use axum::routing::post;
use tower_http::trace::TraceLayer;

/// Routes of the service.
pub fn router() -> Router {
    Router::new()
        .route("/orders/{id}/cancel", post(cancel_order))
        .layer(TraceLayer::new_for_http())
}

/// Cancels an open order.
async fn cancel_order(Path(id): Path<u64>) -> StatusCode {
    if id == 0 {
        tracing::info!(order = id, "order not found");
        return StatusCode::NOT_FOUND;
    }
    tracing::info!(order = id, "order cancelled");
    StatusCode::NO_CONTENT
}
RUST
