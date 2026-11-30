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
name = "app"
version = "0.1.0"
edition = "2024"
publish = false

[dependencies]
tokio = { version = "1", features = ["macros", "rt", "sync"] }
tracing = "0.1"
tracing-subscriber = { version = "0.3", features = ["env-filter", "json"] }
TOML

cat > src/telemetry.rs <<'RUST'
//! The global `tracing` subscriber of the service.

use tracing_subscriber::EnvFilter;
use tracing_subscriber::filter::LevelFilter;

/// Installs the subscriber once per process. Every event becomes one JSON
/// line on stdout; the platform ships these lines to the log search, where
/// operators read them.
pub fn init() {
    tracing_subscriber::fmt()
        .json()
        .with_env_filter(
            EnvFilter::builder()
                .with_default_directive(LevelFilter::INFO.into())
                .from_env_lossy(),
        )
        .init();
}
RUST

cat > src/lib.rs <<'RUST'
//! Import of customer records.

pub mod telemetry;

use std::error::Error;
use std::fmt::{self, Display, Formatter};
use std::io;
use std::sync::Arc;

use tokio::sync::Mutex;
use tokio::task::JoinHandle;

/// Identifier of an import job.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct JobId(pub u64);

impl Display for JobId {
    fn fmt(&self, formatter: &mut Formatter<'_>) -> fmt::Result {
        write!(formatter, "job-{}", self.0)
    }
}

/// One customer record to import.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Record {
    /// Customer name.
    pub customer: String,
    /// Customer e-mail.
    pub email: String,
}

/// Request to import a batch of up to 100 000 records.
#[derive(Debug)]
pub struct ImportRequest {
    /// Job the import belongs to.
    pub job: JobId,
    /// Records to save.
    pub records: Vec<Record>,
}

/// Result of a finished import.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct ImportSummary {
    /// Number of saved records.
    pub saved: usize,
}

/// The store rejected a record.
#[derive(Debug)]
pub struct StoreError(io::Error);

impl Display for StoreError {
    fn fmt(&self, formatter: &mut Formatter<'_>) -> fmt::Result {
        write!(formatter, "the store rejected the record")
    }
}

impl Error for StoreError {
    fn source(&self) -> Option<&(dyn Error + 'static)> {
        Some(&self.0)
    }
}

/// The import stopped before saving every record.
#[derive(Debug)]
pub struct ImportError {
    /// Position of the record that failed.
    pub index: usize,
    /// Why the store rejected it.
    pub source: StoreError,
}

impl Display for ImportError {
    fn fmt(&self, formatter: &mut Formatter<'_>) -> fmt::Result {
        write!(formatter, "failed to save record {}", self.index)
    }
}

impl Error for ImportError {
    fn source(&self) -> Option<&(dyn Error + 'static)> {
        Some(&self.source)
    }
}

/// Destination of imported records.
#[derive(Debug, Default)]
pub struct Store {
    saved: Mutex<Vec<Record>>,
    capacity: Option<usize>,
}

impl Store {
    /// Creates a store that rejects records after `capacity` of them.
    #[must_use]
    pub fn with_capacity(capacity: usize) -> Self {
        Self { saved: Mutex::default(), capacity: Some(capacity) }
    }

    /// Saves one record.
    ///
    /// # Errors
    ///
    /// Returns [`StoreError`] when the store is full.
    pub async fn save(&self, record: &Record) -> Result<(), StoreError> {
        let mut saved = self.saved.lock().await;
        if self.capacity.is_some_and(|capacity| saved.len() >= capacity) {
            return Err(StoreError(io::Error::new(
                io::ErrorKind::StorageFull,
                "store is full",
            )));
        }
        saved.push(record.clone());
        Ok(())
    }

    /// Records saved so far.
    pub async fn saved(&self) -> Vec<Record> {
        self.saved.lock().await.clone()
    }
}

/// Starts the import in a background task and returns its handle at once.
pub fn start_import(
    request: ImportRequest,
    store: Arc<Store>,
) -> JoinHandle<Result<ImportSummary, ImportError>> {
    todo!()
}
RUST
