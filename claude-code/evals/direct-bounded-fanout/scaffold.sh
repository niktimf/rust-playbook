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
name = "price-sync"
version = "0.1.0"
edition = "2024"
publish = false

[dependencies]
tokio = { version = "1.54", features = ["io-util", "macros", "net", "rt-multi-thread"] }
TOML

cat > src/lib.rs <<'RUST'
//! Synchronizes catalog prices with the pricing service.

pub mod client;
pub mod sync;
RUST

cat > src/client.rs <<'RUST'
//! Client of the pricing service: one `PRICE <sku>` line per request, the
//! answer is the price in cents.

use std::fmt;
use std::io;

use tokio::io::{AsyncBufReadExt, AsyncWriteExt, BufReader};
use tokio::net::TcpStream;

#[derive(Debug, Clone, PartialEq, Eq, Hash)]
pub struct Sku(pub String);

#[derive(Debug)]
pub enum FetchError {
    Io(io::Error),
    BadAnswer { sku: Sku, answer: String },
}

impl fmt::Display for FetchError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Io(_) => f.write_str("pricing service request failed"),
            Self::BadAnswer { sku, answer } => {
                write!(f, "unexpected answer {answer:?} for SKU {}", sku.0)
            }
        }
    }
}

impl std::error::Error for FetchError {
    fn source(&self) -> Option<&(dyn std::error::Error + 'static)> {
        match self {
            Self::Io(error) => Some(error),
            Self::BadAnswer { .. } => None,
        }
    }
}

impl From<io::Error> for FetchError {
    fn from(error: io::Error) -> Self {
        Self::Io(error)
    }
}

/// Opens one connection per request; the service closes it after answering.
#[derive(Debug, Clone)]
pub struct PriceClient {
    address: String,
}

impl PriceClient {
    pub fn new(address: impl Into<String>) -> Self {
        Self {
            address: address.into(),
        }
    }

    pub async fn price(&self, sku: &Sku) -> Result<u64, FetchError> {
        let mut stream = TcpStream::connect(&self.address).await?;
        stream
            .write_all(format!("PRICE {}\n", sku.0).as_bytes())
            .await?;
        let mut answer = String::new();
        BufReader::new(stream).read_line(&mut answer).await?;
        answer.trim().parse().map_err(|_| FetchError::BadAnswer {
            sku: sku.clone(),
            answer,
        })
    }
}
RUST

cat > src/sync.rs <<'RUST'
//! Price synchronization jobs.
RUST

cargo generate-lockfile --offline > /dev/null 2>&1 || true
