#!/usr/bin/env bash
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
name = "partner-orders"
version = "0.1.0"
edition = "2024"

[dependencies]
reqwest = { version = "0.12.28", default-features = false, features = ["json"] }
serde = { version = "1", features = ["derive"] }

[dev-dependencies]
tokio = { version = "1", features = ["macros", "rt-multi-thread"] }
TOML
cat > src/lib.rs <<'RUST'
use reqwest::{Client, Response, StatusCode};
use serde::{Deserialize, Serialize};

#[derive(Serialize)]
pub struct Order<'a> {
    pub sku: &'a str,
    pub quantity: u32,
}

#[derive(Deserialize)]
struct Accepted {
    id: String,
}

#[derive(Debug)]
pub enum SendError {
    Http(reqwest::Error),
    Status(StatusCode),
}

pub struct OrderClient {
    http: Client,
    base_url: String,
}

impl OrderClient {
    pub fn new(base_url: String) -> Self {
        Self {
            http: Client::builder()
                .no_proxy()
                .build()
                .expect("create HTTP client"),
            base_url,
        }
    }

    pub async fn submit(&self, key: &str, order: &Order<'_>) -> Result<String, SendError> {
        let mut response = self.send(key, order).await?;
        if response.status() == StatusCode::SERVICE_UNAVAILABLE {
            response = self.send(key, order).await?;
        }
        if !response.status().is_success() {
            return Err(SendError::Status(response.status()));
        }
        let accepted: Accepted = response.json().await.map_err(SendError::Http)?;
        Ok(accepted.id)
    }

    async fn send(&self, key: &str, order: &Order<'_>) -> Result<Response, SendError> {
        self.http
            .post(format!("{}/v1/orders", self.base_url))
            .header("Idempotency-Key", key)
            .json(order)
            .send()
            .await
            .map_err(SendError::Http)
    }
}
RUST
