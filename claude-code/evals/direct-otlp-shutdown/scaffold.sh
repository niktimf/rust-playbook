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
name = "quotes"
version = "0.1.0"
edition = "2024"
publish = false

[dependencies]
axum = "0.8"
tokio = { version = "1", features = ["macros", "net", "rt-multi-thread", "signal"] }
tower-http = { version = "0.7", features = ["trace"] }
tracing = "0.1"
tracing-subscriber = { version = "0.3", features = ["env-filter", "json"] }
TOML

cat > src/main.rs <<'RUST'
//! Quote service: answers the last price of a symbol.

mod app;
mod http;
mod telemetry;

use std::process::ExitCode;

#[tokio::main]
async fn main() -> ExitCode {
    app::run(shutdown_signal()).await
}

/// Resolves on Ctrl-C or on SIGTERM, which the platform sends on deploy.
async fn shutdown_signal() {
    let ctrl_c = async {
        if tokio::signal::ctrl_c().await.is_err() {
            std::future::pending::<()>().await;
        }
    };
    let terminate = async {
        match tokio::signal::unix::signal(
            tokio::signal::unix::SignalKind::terminate(),
        ) {
            Ok(mut signal) => {
                signal.recv().await;
            }
            Err(_) => std::future::pending::<()>().await,
        }
    };
    tokio::select! {
        () = ctrl_c => {}
        () = terminate => {}
    }
}
RUST

cat > src/app.rs <<'RUST'
//! The application: installs telemetry, serves HTTP until the shutdown
//! signal and chooses the exit code.

use std::process::ExitCode;

use tokio::net::TcpListener;

use crate::{http, telemetry};

/// Address the service listens on.
const ADDRESS: &str = "0.0.0.0:8080";

/// Runs the service until `shutdown` resolves and the requests in flight
/// are answered.
pub(crate) async fn run(
    shutdown: impl Future<Output = ()> + Send + 'static,
) -> ExitCode {
    telemetry::init();
    let listener = match TcpListener::bind(ADDRESS).await {
        Ok(listener) => listener,
        Err(error) => {
            tracing::error!(%error, address = ADDRESS, "cannot listen");
            return ExitCode::FAILURE;
        }
    };
    tracing::info!(address = ADDRESS, "listening");
    let served = axum::serve(listener, http::router())
        .with_graceful_shutdown(shutdown)
        .await;
    match served {
        Ok(()) => {
            tracing::info!("stopped");
            ExitCode::SUCCESS
        }
        Err(error) => {
            tracing::error!(%error, "server failed");
            ExitCode::FAILURE
        }
    }
}
RUST

cat > src/telemetry.rs <<'RUST'
//! The global `tracing` subscriber of the service.

use tracing_subscriber::EnvFilter;
use tracing_subscriber::filter::LevelFilter;

/// Installs the subscriber once per process: every event becomes one JSON
/// line on stdout, which the platform ships to the log search.
pub(crate) fn init() {
    tracing_subscriber::fmt()
        .json()
        .with_env_filter(
            EnvFilter::builder()
                .with_default_directive(LevelFilter::INFO.into())
                .from_env_lossy(),
        )
        .init();
}
RUST

cat > src/http.rs <<'RUST'
//! HTTP transport of the quote service.

use axum::Router;
use axum::extract::{Path, Request};
use axum::http::StatusCode;
use axum::routing::get;
use tower_http::trace::{DefaultOnResponse, TraceLayer};
use tracing::Level;

/// Routes of the service. Every request runs inside its `request` span.
pub(crate) fn router() -> Router {
    Router::new()
        .route("/quotes/{symbol}", get(quote))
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
}

/// Last price of `symbol` in cents.
async fn quote(Path(symbol): Path<String>) -> Result<String, StatusCode> {
    match symbol.as_str() {
        "ACME" => Ok("12345".to_owned()),
        _ => Err(StatusCode::NOT_FOUND),
    }
}
RUST
