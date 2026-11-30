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
name = "upload-gateway"
version = "0.1.0"
edition = "2024"
publish = false

[dependencies]
thiserror = "2"
TOML

cat > src/lib.rs <<'RUST'
//! Multipart uploads of a storage gateway. A client opens an upload, sends
//! its parts and completes it. The gateway keeps the uploads of a session
//! in `Uploads` and changes an upload in place on each request. The order
//! of requests comes from clients, so a request in the wrong state is an
//! error for the client, not a bug.

use std::collections::BTreeMap;

use thiserror::Error;

/// Identifier of an upload within a session.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
pub struct UploadId(pub u64);

/// Checksum of a completed body, computed by the gateway.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Etag(pub String);

#[derive(Debug, Clone, Copy, PartialEq, Eq, Error)]
pub enum AppendError {
    #[error("the upload no longer receives parts")]
    NotReceiving,
}

/// Where an upload is. Bodies reach 512 MiB.
#[derive(Debug)]
pub enum UploadState {
    Receiving { body: Vec<u8> },
    Stored { body: Vec<u8>, etag: Etag },
    Aborted,
}

#[derive(Debug)]
pub struct Upload {
    state: UploadState,
}

impl Upload {
    #[must_use]
    pub const fn new() -> Self {
        Self { state: UploadState::Receiving { body: Vec::new() } }
    }

    /// Appends the next part to the body.
    ///
    /// # Errors
    ///
    /// When the upload is completed or aborted.
    pub fn append(&mut self, part: &[u8]) -> Result<(), AppendError> {
        match &mut self.state {
            UploadState::Receiving { body } => {
                body.extend_from_slice(part);
                Ok(())
            }
            UploadState::Stored { .. } | UploadState::Aborted => {
                Err(AppendError::NotReceiving)
            }
        }
    }

    pub fn abort(&mut self) {
        self.state = UploadState::Aborted;
    }

    /// The body received so far, or the stored body; empty after abort.
    #[must_use]
    pub fn body(&self) -> &[u8] {
        match &self.state {
            UploadState::Receiving { body } | UploadState::Stored { body, .. } => body,
            UploadState::Aborted => &[],
        }
    }

    #[must_use]
    pub const fn state(&self) -> &UploadState {
        &self.state
    }
}

impl Default for Upload {
    fn default() -> Self {
        Self::new()
    }
}

/// The uploads of one session.
#[derive(Debug, Default)]
pub struct Uploads {
    uploads: BTreeMap<UploadId, Upload>,
}

impl Uploads {
    pub fn open(&mut self, id: UploadId) {
        self.uploads.insert(id, Upload::new());
    }

    pub fn get_mut(&mut self, id: UploadId) -> Option<&mut Upload> {
        self.uploads.get_mut(&id)
    }
}
RUST
