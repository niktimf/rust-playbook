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
name = "quote-api"
version = "0.1.0"
edition = "2024"
publish = false

[dependencies]
axum = "0.8"
serde = { version = "1", features = ["derive"] }
serde_json = "1"
tokio = { version = "1", features = ["macros", "rt-multi-thread", "net"] }
TOML
cat > src/main.rs <<'RUST'
//! Quote API of the pricing service.
//!
//! Serves about 30 000 requests per second on 16 cores. Every request body is
//! JSON that is deserialized into owned structs, priced, and answered with a
//! JSON body built per request; a DHAT run shows about 60 heap allocations
//! per request.

use axum::{Json, Router, routing::post};
use serde::{Deserialize, Serialize};

#[derive(Debug, Deserialize)]
struct QuoteRequest {
    instrument: String,
    side: String,
    quantity: u64,
    tags: Vec<String>,
}

#[derive(Debug, Serialize)]
struct QuoteResponse {
    instrument: String,
    price_cents: u64,
    notes: Vec<String>,
}

async fn quote(Json(request): Json<QuoteRequest>) -> Json<QuoteResponse> {
    let price_cents = request.quantity * 100;
    let notes = request
        .tags
        .iter()
        .map(|tag| format!("{tag} via {}", request.side))
        .collect();
    Json(QuoteResponse {
        instrument: request.instrument,
        price_cents,
        notes,
    })
}

#[tokio::main]
async fn main() -> std::io::Result<()> {
    let app = Router::new().route("/quote", post(quote));
    let listener = tokio::net::TcpListener::bind("0.0.0.0:8080").await?;
    axum::serve(listener, app).await
}
RUST
