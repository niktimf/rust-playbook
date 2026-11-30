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
futures = "0.3"
reqwest = { version = "0.12", default-features = false, features = ["json", "rustls-tls"] }
serde = { version = "1", features = ["derive"] }
thiserror = "2"
url = { version = "2", features = ["serde"] }
TOML
cat > src/lib.rs <<'RUST'
//! Client of a network measurement API.

use url::Url;

/// A measurement probe.
#[derive(Debug, Clone, PartialEq, Eq, serde::Deserialize)]
pub struct Probe {
    /// Probe id.
    pub id: u64,
    /// Country code of the probe.
    pub country_code: String,
}

/// Why fetching probes failed.
#[derive(Debug, thiserror::Error)]
pub enum ProbeError {
    /// The request failed or the response was not valid JSON.
    #[error("request failed")]
    Http(#[from] reqwest::Error),
    /// The API kept returning `next` links past the page limit.
    #[error("more than {limit} pages")]
    TooManyPages {
        /// The page limit.
        limit: usize,
    },
}

/// Reads probes from the API.
#[derive(Debug, Clone)]
pub struct MeasurementClient {
    http: reqwest::Client,
    probes_url: Url,
}

impl MeasurementClient {
    /// Creates a client for the probes endpoint.
    #[must_use]
    pub const fn new(http: reqwest::Client, probes_url: Url) -> Self {
        Self { http, probes_url }
    }

    /// Returns the probes of all pages.
    ///
    /// # Errors
    ///
    /// Returns [`ProbeError`] when a request fails or the API has more pages
    /// than the limit.
    pub async fn probes(&self) -> Result<Vec<Probe>, ProbeError> {
        todo!()
    }
}
RUST
