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
cargo init --lib --quiet --vcs none --name app .
cat >> Cargo.toml <<'TOML'
reqwest = { version = "0.12", default-features = false, features = ["json", "rustls-tls"] }
serde = { version = "1", features = ["derive"] }
thiserror = "2"
url = "2"
TOML
cat > src/lib.rs <<'RUST'
//! Stock quotes client.

use url::Url;

/// A quote of a stock.
#[derive(Debug, Clone, PartialEq, serde::Deserialize)]
pub struct Quote {
    /// Ticker.
    pub symbol: String,
    /// Price in cents.
    pub price_cents: u64,
}

/// Why a quote could not be fetched.
#[derive(Debug, thiserror::Error)]
pub enum QuoteError {
    /// The request failed.
    #[error("request failed")]
    Http(#[from] reqwest::Error),
}

/// Fetches the quote of one symbol.
pub async fn fetch_quote(
    http: &reqwest::Client,
    base_url: &Url,
    symbol: &str,
) -> Result<Quote, QuoteError> {
    todo!()
}
RUST
