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
name = "relay-session"
version = "0.1.0"
edition = "2024"
publish = false

[dependencies]
thiserror = "2"
tokio = { version = "1", features = ["io-util", "macros", "rt", "sync", "time"] }

[dev-dependencies]
tokio = { version = "1", features = ["io-util", "macros", "rt", "sync", "time", "test-util"] }
TOML

cat > src/lib.rs <<'RUST'
//! Relay server: one session per connected peer.

pub mod session;
RUST

cat > src/session.rs <<'RUST'
//! One relay session. Frames from the peer go to the relay inbox, and the
//! session pings the peer so that the peer's idle timer does not close the
//! connection.

use std::time::Duration;

use thiserror::Error;
use tokio::io::{AsyncRead, AsyncWrite};
use tokio::sync::mpsc;

/// The peer closes a connection that has sent it nothing for 15 seconds.
pub const PING_INTERVAL: Duration = Duration::from_secs(5);

/// The ping is a frame with an empty payload.
pub const PING: [u8; 4] = [0, 0, 0, 0];

/// Largest payload a peer may send.
pub const MAX_PAYLOAD: u32 = 64 * 1024;

#[derive(Debug, Error)]
pub enum SessionError {
    #[error("peer sent a frame of {0} bytes, the limit is {MAX_PAYLOAD}")]
    TooLarge(u32),
    #[error("connection failed")]
    Io(#[from] std::io::Error),
    #[error("the relay inbox is closed")]
    InboxClosed,
}

/// Runs the session until the peer closes the connection.
///
/// A frame is a 4-byte big-endian payload length followed by the payload.
/// Each payload goes to `inbox`; `PING` goes to `writer` every
/// `PING_INTERVAL`. Returns `Ok(())` when the peer closes the connection
/// between frames.
pub async fn run_session<R, W>(
    reader: R,
    writer: W,
    inbox: mpsc::Sender<Vec<u8>>,
) -> Result<(), SessionError>
where
    R: AsyncRead + Unpin,
    W: AsyncWrite + Unpin,
{
    todo!("read frames into the inbox and ping the peer")
}
RUST

