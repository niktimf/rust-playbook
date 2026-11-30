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
cargo init --lib --quiet --vcs none --name gateway_sessions .
cat > src/lib.rs <<'RUST'
//! Session registry of the gateway.
//!
//! The gateway runs on 32- to 64-core machines with one request thread per
//! core. Every request looks up its session; logins and logouts insert and
//! remove sessions. An off-CPU profile under production load shows request
//! threads waiting on the lock of `Registry`. The critical sections are
//! already short: one map operation each.

use std::collections::HashMap;
use std::sync::{Mutex, MutexGuard, PoisonError};

/// Identifier of a session.
pub type SessionId = u64;

/// Session data.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Session {
    pub user: u64,
    pub expires_at_unix: u64,
}

/// Sessions shared by all request threads.
#[derive(Debug, Default)]
pub struct Registry {
    sessions: Mutex<HashMap<SessionId, Session>>,
}

impl Registry {
    /// Empty registry.
    #[must_use]
    pub fn new() -> Self {
        Self::default()
    }

    /// Inserts `session` and returns the session it replaced.
    pub fn insert(&self, id: SessionId, session: Session) -> Option<Session> {
        self.lock().insert(id, session)
    }

    /// Session stored under `id`.
    #[must_use]
    pub fn get(&self, id: SessionId) -> Option<Session> {
        self.lock().get(&id).cloned()
    }

    /// Removes the session stored under `id`.
    pub fn remove(&self, id: SessionId) -> Option<Session> {
        self.lock().remove(&id)
    }

    /// Number of sessions.
    #[must_use]
    pub fn len(&self) -> usize {
        self.lock().len()
    }

    /// Whether the registry holds no sessions.
    #[must_use]
    pub fn is_empty(&self) -> bool {
        self.len() == 0
    }

    // Every map operation leaves the map consistent, so a panic in another
    // thread does not break it.
    fn lock(&self) -> MutexGuard<'_, HashMap<SessionId, Session>> {
        self.sessions.lock().unwrap_or_else(PoisonError::into_inner)
    }
}
RUST
