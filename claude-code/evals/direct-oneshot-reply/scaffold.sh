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
# The project sets `hooks = true`; the checks also need the switch of the user.
mkdir -p "$HOME/.local/state/rust-playbook"
touch "$HOME/.local/state/rust-playbook/checks-enabled"

mkdir -p src

cat > Cargo.toml <<'TOML'
[package]
name = "session-store"
version = "0.1.0"
edition = "2024"
publish.workspace = true

[lints]
workspace = true

[dependencies]
thiserror = "2"
tokio = { version = "1", features = ["macros", "rt-multi-thread", "sync", "time"] }
tracing = "0.1"

[workspace]
members = ["."]

[workspace.package]
publish = false

[workspace.metadata.rust-playbook]
hooks = true

[workspace.lints.rust]
unsafe_code = "forbid"
missing_debug_implementations = "warn"

[workspace.lints.clippy]
pedantic = { level = "warn", priority = -1 }
nursery = { level = "warn", priority = -1 }
must_use_candidate = "allow"
unwrap_used = "warn"
expect_used = "warn"
panic = "warn"
todo = "warn"
unimplemented = "warn"
# Errors are handled or propagated with their source, never dropped.
map_err_ignore = "warn"
let_underscore_must_use = "warn"
unused_result_ok = "warn"
# `let _ = expr` names the type of what it drops.
let_underscore_untyped = "warn"
print_stdout = "warn"
print_stderr = "warn"
TOML

cat > clippy.toml <<'TOML'
allow-unwrap-in-tests = true
allow-expect-in-tests = true
allow-panic-in-tests = true
TOML

cat > src/lib.rs <<'RUST'
//! Session store of the API gateway.

pub mod store;
RUST

cat > src/store.rs <<'RUST'
//! An in-memory session store owned by one task.
//!
//! Other tasks talk to it through a `StoreHandle`: the handle sends a
//! command over an mpsc channel and waits for the reply on a oneshot
//! channel, up to its timeout.

use std::collections::BTreeMap;
use std::time::Duration;

use thiserror::Error;
use tokio::sync::{mpsc, oneshot};
use tokio::task::JoinHandle;
use tokio::time::timeout;

#[derive(Debug)]
enum Command {
    /// Reply: the value of `key`, if any.
    Get {
        key: String,
        reply: oneshot::Sender<Option<String>>,
    },
    /// Reply: the previous value of `key`, if any.
    Set {
        key: String,
        value: String,
        reply: oneshot::Sender<Option<String>>,
    },
}

#[derive(Debug, Error, PartialEq, Eq)]
pub enum StoreError {
    #[error("the store task has stopped")]
    Stopped,
    #[error("no reply within {0:?}")]
    Timeout(Duration),
}

#[derive(Clone, Debug)]
pub struct StoreHandle {
    commands: mpsc::Sender<Command>,
    reply_timeout: Duration,
}

impl StoreHandle {
    /// The same store with another reply timeout.
    #[must_use]
    pub fn with_timeout(&self, reply_timeout: Duration) -> Self {
        Self {
            commands: self.commands.clone(),
            reply_timeout,
        }
    }

    /// The value of `key`.
    ///
    /// # Errors
    ///
    /// `Stopped` when the store task is gone, `Timeout` when the reply does
    /// not come within the timeout of this handle.
    pub async fn get(&self, key: &str) -> Result<Option<String>, StoreError> {
        let (reply, answer) = oneshot::channel();
        let command = Command::Get {
            key: key.to_owned(),
            reply,
        };
        self.request(command, answer).await
    }

    /// Stores `value` under `key` and returns the previous value.
    ///
    /// # Errors
    ///
    /// `Stopped` when the store task is gone, `Timeout` when the reply does
    /// not come within the timeout of this handle.
    pub async fn set(&self, key: &str, value: &str) -> Result<Option<String>, StoreError> {
        let (reply, answer) = oneshot::channel();
        let command = Command::Set {
            key: key.to_owned(),
            value: value.to_owned(),
            reply,
        };
        self.request(command, answer).await
    }

    async fn request(
        &self,
        command: Command,
        answer: oneshot::Receiver<Option<String>>,
    ) -> Result<Option<String>, StoreError> {
        if self.commands.send(command).await.is_err() {
            return Err(StoreError::Stopped);
        }
        match timeout(self.reply_timeout, answer).await {
            Ok(Ok(value)) => Ok(value),
            Ok(Err(_)) => Err(StoreError::Stopped),
            Err(_) => Err(StoreError::Timeout(self.reply_timeout)),
        }
    }
}

async fn run(mut commands: mpsc::Receiver<Command>) {
    let entries: BTreeMap<String, String> = BTreeMap::new();
    while let Some(command) = commands.recv().await {
        // Not implemented yet: apply the command to `entries` and reply.
        match command {
            Command::Get { key, reply } => {
                tracing::debug!(%key, entries = entries.len(), "get ignored");
                drop(reply);
            }
            Command::Set { key, value, reply } => {
                tracing::debug!(%key, %value, "set ignored");
                drop(reply);
            }
        }
    }
}

/// Starts the store task. The task ends when every handle is dropped; its
/// `JoinHandle` reports a panic of the task.
pub fn spawn(capacity: usize, reply_timeout: Duration) -> (StoreHandle, JoinHandle<()>) {
    let (commands, receiver) = mpsc::channel(capacity);
    let task = tokio::spawn(run(receiver));
    let handle = StoreHandle {
        commands,
        reply_timeout,
    };
    (handle, task)
}
RUST
