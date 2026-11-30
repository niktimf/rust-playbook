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
name = "feed-agent"
version = "0.1.0"
edition = "2024"
publish = false

[dependencies]
tokio = { version = "1.54", features = ["io-util", "macros", "net", "rt-multi-thread"] }
TOML

cat > src/client.rs <<'RUST'
//! Client of the line-based feed protocol.

use std::fmt;
use std::io;

use tokio::io::AsyncWriteExt;
use tokio::net::TcpStream;

#[derive(Debug)]
pub enum FeedError {
    Io(io::Error),
}

impl fmt::Display for FeedError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Io(_) => f.write_str("feed connection failed"),
        }
    }
}

impl std::error::Error for FeedError {
    fn source(&self) -> Option<&(dyn std::error::Error + 'static)> {
        match self {
            Self::Io(error) => Some(error),
        }
    }
}

impl From<io::Error> for FeedError {
    fn from(error: io::Error) -> Self {
        Self::Io(error)
    }
}

pub struct FeedClient {
    address: String,
    stream: Option<TcpStream>,
}

impl FeedClient {
    pub fn new(address: impl Into<String>) -> Self {
        Self {
            address: address.into(),
            stream: None,
        }
    }

    pub async fn connect(&mut self) -> Result<(), FeedError> {
        self.stream = Some(TcpStream::connect(&self.address).await?);
        Ok(())
    }

    pub async fn close(&mut self) -> Result<(), FeedError> {
        if let Some(mut stream) = self.stream.take() {
            stream.shutdown().await?;
        }
        Ok(())
    }
}
RUST

cat > src/main.rs <<'RUST'
mod client;

use client::{FeedClient, FeedError};

const FEED_ADDRESS: &str = "127.0.0.1:7400";

fn readings() -> Vec<(String, f64)> {
    vec![("boiler".to_owned(), 71.5), ("pump".to_owned(), 3.2)]
}

#[tokio::main]
async fn main() -> Result<(), FeedError> {
    let mut client = FeedClient::new(FEED_ADDRESS);
    client.connect().await?;
    for (sensor, value) in readings() {
        println!("{sensor} {value}");
    }
    client.close().await
}
RUST

cargo generate-lockfile --offline > /dev/null 2>&1 || true
