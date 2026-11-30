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
name = "catalog-sync"
version = "0.1.0"
edition = "2024"
publish = false

[dependencies]
reqwest = { version = "0.12", default-features = false, features = ["json", "rustls-tls"] }
serde = { version = "1", features = ["derive"] }
thiserror = "2"
tokio = { version = "1", features = ["macros", "rt-multi-thread"] }
url = "2"
TOML

cat > src/lib.rs <<'RUST'
//! Copies the product catalog of the supplier into the shop.

pub mod client;
RUST

cat > src/client.rs <<'RUST'
//! Client of the supplier catalog API (`GET /products`).

use reqwest::StatusCode;
use serde::Deserialize;
use thiserror::Error;
use url::Url;

/// Opaque position in the catalog, returned with each page.
#[derive(Debug, Clone, PartialEq, Eq, Deserialize)]
pub struct Cursor(pub String);

/// Value of the `ETag` header of an earlier response.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ETag(pub String);

#[derive(Debug, Clone, PartialEq, Eq, Deserialize)]
pub struct Product {
    pub sku: String,
    pub title: String,
}

#[derive(Debug, Clone, PartialEq, Eq, Deserialize)]
pub struct Page {
    pub products: Vec<Product>,
    pub next: Option<Cursor>,
}

#[derive(Debug, Error)]
pub enum CatalogError {
    #[error("catalog request failed")]
    Request(#[from] reqwest::Error),
    #[error("catalog answered {0}")]
    Status(StatusCode),
}

#[derive(Debug, Clone)]
pub struct Catalog {
    http: reqwest::Client,
    products: Url,
}

impl Catalog {
    const PAGE_SIZE: &'static str = "200";

    #[must_use]
    pub const fn new(http: reqwest::Client, products: Url) -> Self {
        Self { http, products }
    }

    /// The first page of the catalog.
    ///
    /// # Errors
    ///
    /// When the request fails or the API answers with an error status.
    pub async fn page(&self) -> Result<Page, CatalogError> {
        let response = self
            .http
            .get(self.products.clone())
            .query(&[("limit", Self::PAGE_SIZE)])
            .send()
            .await?;
        let status = response.status();
        if !status.is_success() {
            return Err(CatalogError::Status(status));
        }
        let page = response.json::<Page>().await?;
        Ok(page)
    }
}
RUST
