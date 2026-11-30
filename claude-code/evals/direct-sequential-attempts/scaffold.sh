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
name = "channel-probe"
version = "0.1.0"
edition = "2024"
publish = false

[dependencies]
tokio = { version = "1.54", features = ["io-util", "macros", "net", "rt-multi-thread", "time"] }
TOML

cat > src/lib.rs <<'RUST'
//! Health probe of proxy channels: downloads a test file through a channel
//! and reports how the download went.

pub mod probe;
RUST

cat > src/probe.rs <<'RUST'
//! Downloads through one channel.

use std::num::NonZeroUsize;
use std::time::Duration;

use tokio::io::{AsyncReadExt, AsyncWriteExt};
use tokio::net::TcpStream;
use tokio::time::Instant;

/// What to download through a channel and how many times.
#[derive(Debug, Clone)]
pub struct DownloadTarget {
    /// `host:port` of the channel's local proxy endpoint.
    pub address: String,
    pub path: String,
    pub total: Duration,
    pub attempts: NonZeroUsize,
}

/// How one download went.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Download {
    Complete { bytes: usize, took: Duration },
    TimedOut { bytes: usize },
    Failed(String),
}

/// The report of one channel.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ChannelReport {
    pub channel: String,
    pub downloads: Vec<Download>,
}

/// Downloads `target` once over a connection of its own.
pub async fn fetch(target: &DownloadTarget) -> Download {
    let started = Instant::now();
    match tokio::time::timeout(target.total, read_all(target)).await {
        Ok(Ok(bytes)) => Download::Complete {
            bytes,
            took: started.elapsed(),
        },
        Ok(Err(error)) => Download::Failed(error.to_string()),
        Err(_) => Download::TimedOut { bytes: 0 },
    }
}

async fn read_all(target: &DownloadTarget) -> std::io::Result<usize> {
    let mut stream = TcpStream::connect(&target.address).await?;
    let request = format!(
        "GET {} HTTP/1.1\r\nHost: probe\r\nConnection: close\r\n\r\n",
        target.path
    );
    stream.write_all(request.as_bytes()).await?;
    let mut body = Vec::new();
    stream.read_to_end(&mut body).await
}

/// Probes one channel.
pub async fn probe_channel(channel: &str, target: &DownloadTarget) -> ChannelReport {
    ChannelReport {
        channel: channel.to_owned(),
        downloads: vec![fetch(target).await],
    }
}
RUST

cargo generate-lockfile --offline > /dev/null 2>&1 || true
