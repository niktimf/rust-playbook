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
name = "channel-health"
version = "0.1.0"
edition = "2024"
publish = false

[dependencies]
tokio = { version = "1.54", features = ["fs", "io-util", "macros", "net", "process", "rt-multi-thread", "sync", "time"] }
TOML

cat > src/lib.rs <<'RUST'
//! Health check of proxy channels: every enabled channel is probed through
//! its own Xray tunnel.

pub mod config;
pub mod model;
pub mod probe;
pub mod run;
RUST

cat > src/config.rs <<'RUST'
//! Settings of one health check run.

use std::path::PathBuf;
use std::time::Duration;

/// URL that answers with the caller's IP address.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct EchoUrl(pub String);

/// A file to download through every tunnel.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct DownloadTarget {
    pub url: String,
    pub total: Duration,
}

#[derive(Debug, Clone)]
pub struct Config {
    pub no_channels: bool,
    pub concurrency: usize,
    pub probe_timeout: Duration,
    pub echo_url: EchoUrl,
    pub download: Option<DownloadTarget>,
    pub xray: PathBuf,
}
RUST

cat > src/model.rs <<'RUST'
//! Channels as the panel serves them.

/// Where a channel's traffic leaves the tunnel.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Outbound {
    pub tag: String,
    pub address: String,
}

#[derive(Debug, Clone)]
pub struct Channel {
    pub name: String,
    pub enabled: bool,
    pub selector: bool,
    pub outbound: Option<Outbound>,
}

#[derive(Debug, Clone)]
pub struct Snapshot {
    pub channels: Vec<Channel>,
    pub hwid_stub: bool,
}

/// A verdict reached without a tunnel.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Verdict {
    Disabled,
    NoOutbound,
}

/// What to do with a channel before probing.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Precheck {
    Decided(Verdict),
    /// An auto-select entry: judged by its balancer, not by a tunnel.
    Selector,
    Probe {
        expect: String,
    },
}

pub fn precheck(channel: &Channel) -> Precheck {
    if !channel.enabled {
        return Precheck::Decided(Verdict::Disabled);
    }
    if channel.selector {
        return Precheck::Selector;
    }
    match &channel.outbound {
        None => Precheck::Decided(Verdict::NoOutbound),
        Some(_) => Precheck::Probe {
            expect: channel.name.clone(),
        },
    }
}
RUST

cat > src/probe.rs <<'RUST'
//! One probe: start Xray for an outbound and ask the echo URL through it.

use std::path::Path;
use std::time::Duration;

use tokio::io::{AsyncReadExt, AsyncWriteExt};
use tokio::net::TcpStream;

use crate::config::EchoUrl;
use crate::model::Outbound;

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ProbeOutcome {
    pub exit_ip: Option<String>,
    pub attempts: u32,
}

/// Probes `outbound`, trying again once when the tunnel did not come up.
pub async fn probe_retrying(
    binary: &Path,
    outbound: &Outbound,
    timeout: Duration,
    echo: &EchoUrl,
) -> ProbeOutcome {
    const ATTEMPTS: u32 = 2;
    for attempt in 1..=ATTEMPTS {
        if let Some(ip) = probe_once(binary, outbound, timeout, echo).await {
            return ProbeOutcome {
                exit_ip: Some(ip),
                attempts: attempt,
            };
        }
    }
    ProbeOutcome {
        exit_ip: None,
        attempts: ATTEMPTS,
    }
}

async fn probe_once(
    binary: &Path,
    outbound: &Outbound,
    timeout: Duration,
    echo: &EchoUrl,
) -> Option<String> {
    let mut xray = tokio::process::Command::new(binary)
        .arg("run")
        .arg(&outbound.tag)
        .kill_on_drop(true)
        .spawn()
        .ok()?;
    let answer = tokio::time::timeout(timeout, ask(&outbound.address, &echo.0))
        .await
        .ok()?
        .ok();
    xray.kill().await.ok()?;
    answer
}

async fn ask(address: &str, url: &str) -> std::io::Result<String> {
    let mut stream = TcpStream::connect(address).await?;
    let request = format!("GET {url} HTTP/1.1\r\nHost: echo\r\nConnection: close\r\n\r\n");
    stream.write_all(request.as_bytes()).await?;
    let mut body = String::new();
    stream.read_to_string(&mut body).await?;
    Ok(body.trim().to_owned())
}
RUST

cat > src/run.rs <<'RUST'
//! The probe stage of a run.

use std::path::PathBuf;
use std::sync::Arc;

use tokio::sync::Semaphore;
use tokio::task::JoinSet;

use crate::config::Config;
use crate::model::{Precheck, Snapshot, Verdict, precheck};
use crate::probe::{ProbeOutcome, probe_retrying};

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum ProbeResult {
    Decided(Verdict),
    Probed {
        expect: String,
        outcome: ProbeOutcome,
    },
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum ProbeStage {
    Skipped,
    SetupFailed(String),
    /// Results by channel index; selectors have none.
    Done(Vec<(usize, ProbeResult)>),
}

const HWID_STUB_DETAIL: &str = "the panel serves a HWID stub, channels are not real";

async fn xray_binary(config: &Config) -> Result<PathBuf, String> {
    tokio::fs::metadata(&config.xray)
        .await
        .map(|_| config.xray.clone())
        .map_err(|error| format!("xray binary {}: {error}", config.xray.display()))
}

pub async fn probe_all(snapshot: &Snapshot, config: &Config) -> ProbeStage {
    if config.no_channels {
        return ProbeStage::Skipped;
    }
    if snapshot.hwid_stub {
        return ProbeStage::SetupFailed(HWID_STUB_DETAIL.to_string());
    }
    let binary = match xray_binary(config).await {
        Ok(b) => b,
        Err(why) => return ProbeStage::SetupFailed(why),
    };
    let limit = Arc::new(Semaphore::new(config.concurrency));
    let mut list = Vec::new();
    let mut set = JoinSet::new();
    for (idx, channel) in snapshot.channels.iter().enumerate() {
        match precheck(channel) {
            Precheck::Decided(r) => list.push((idx, ProbeResult::Decided(r))),
            // A selector has no tunnel of its own.
            Precheck::Selector => {}
            Precheck::Probe { expect } => {
                let limit = Arc::clone(&limit);
                let binary = binary.clone();
                let outbound = channel
                    .outbound
                    .clone()
                    .expect("a probeable channel carries an outbound");
                let (timeout, echo) = (config.probe_timeout, config.echo_url.clone());
                set.spawn(async move {
                    let _permit = limit
                        .acquire_owned()
                        .await
                        .expect("the semaphore is never closed");
                    let outcome = probe_retrying(&binary, &outbound, timeout, &echo).await;
                    (idx, ProbeResult::Probed { expect, outcome })
                });
            }
        }
    }
    list.extend(collect(set).await);
    ProbeStage::Done(list)
}

async fn collect(mut set: JoinSet<(usize, ProbeResult)>) -> Vec<(usize, ProbeResult)> {
    let mut out = Vec::new();
    while let Some(joined) = set.join_next().await {
        match joined {
            Ok(result) => out.push(result),
            Err(error) if error.is_panic() => std::panic::resume_unwind(error.into_panic()),
            Err(_) => {}
        }
    }
    out
}
RUST

cargo generate-lockfile --offline > /dev/null 2>&1 || true
