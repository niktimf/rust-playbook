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
tokio = { version = "1", features = ["macros", "rt", "sync", "time", "test-util"] }
TOML
cat > src/lib.rs <<'RUST'
//! Session with the exchange gateway.

use std::error::Error;
use std::fmt::{self, Display, Formatter};
use std::time::Duration;

use tokio::sync::mpsc;

/// The gateway drops a session that sends no heartbeat for this long.
pub const GATEWAY_IDLE_LIMIT: Duration = Duration::from_secs(15);

/// Interval between heartbeats sent to the gateway.
pub const HEARTBEAT_INTERVAL: Duration = Duration::from_secs(5);

/// Message received from the gateway.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Inbound {
    /// Sequence number the session acknowledges.
    pub seq: u64,
}

/// Message the session sends to the gateway.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Outbound {
    /// Keeps the session alive.
    Heartbeat,
    /// Acknowledges the inbound message with this sequence number.
    Ack(u64),
}

/// The gateway closed its side of the outbound channel.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct GatewayClosed;

impl Display for GatewayClosed {
    fn fmt(&self, formatter: &mut Formatter<'_>) -> fmt::Result {
        write!(formatter, "the gateway closed the outbound channel")
    }
}

impl Error for GatewayClosed {}

/// Runs the session until `inbound` closes.
///
/// # Errors
///
/// Returns [`GatewayClosed`] when a message cannot be sent to the gateway.
pub async fn run_session(
    inbound: mpsc::Receiver<Inbound>,
    outbound: mpsc::Sender<Outbound>,
) -> Result<(), GatewayClosed> {
    todo!()
}
RUST
