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
//! Serves about 30 000 requests per second on 16 cores. A request lives only
//! while its handler runs: nothing from it is stored after the response is
//! sent. DHAT on a replay of production traffic shows about 60 heap
//! allocations per request; most of them are the `String` and `Vec` fields of
//! `QuoteRequest` that serde_json fills from the body. Traders type the
//! `comment` and the `tags` by hand, so they may contain any characters.

use axum::{Json, Router, routing::post};
use serde::{Deserialize, Serialize};

#[derive(Debug, Deserialize)]
struct QuoteRequest {
    client_id: String,
    instrument: String,
    side: String,
    quantity: u64,
    tags: Vec<String>,
    comment: Option<String>,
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
        .map(|tag| format!("{tag} for {} via {}", request.client_id, request.side))
        .chain(request.comment.iter().map(|comment| format!("comment: {comment}")))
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
