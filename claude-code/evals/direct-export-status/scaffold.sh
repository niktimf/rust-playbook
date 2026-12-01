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
name = "exports"
version = "0.1.0"
edition = "2024"
publish = false

[dependencies]
thiserror = "2"
tokio = { version = "1", features = ["fs", "rt-multi-thread", "macros", "sync", "time"] }
tracing = "0.1"

[dev-dependencies]
tempfile = "3"
TOML

cat > src/lib.rs <<'RUST'
//! Customer exports written page by page to a directory.

pub mod export;
pub mod service;
RUST

cat > src/export.rs <<'RUST'
use std::fmt;
use std::path::PathBuf;

use thiserror::Error;

/// Identifier of one export.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub struct ExportId(pub u64);

impl fmt::Display for ExportId {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "exp-{}", self.0)
    }
}

/// Customer whose orders are exported.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct CustomerId(pub u64);

#[derive(Debug, Error)]
pub enum ExportError {
    #[error("cannot write page {page} of {export}")]
    Write {
        export: ExportId,
        page: u32,
        #[source]
        source: std::io::Error,
    },
}

/// Writes the pages of an export into `dir`.
#[derive(Debug)]
pub struct Exporter {
    dir: PathBuf,
    pages: u32,
}

impl Exporter {
    pub fn new(dir: PathBuf, pages: u32) -> Self {
        Self { dir, pages }
    }

    /// Writes every page; returns the number of pages written.
    pub async fn run(&self, export: ExportId, customer: CustomerId) -> Result<u32, ExportError> {
        for page in 1..=self.pages {
            let path = self.dir.join(format!("{export}-{page}.csv"));
            let body = format!("customer,page\n{},{page}\n", customer.0);
            tokio::fs::write(&path, body)
                .await
                .map_err(|source| ExportError::Write { export, page, source })?;
        }
        Ok(self.pages)
    }
}
RUST

cat > src/service.rs <<'RUST'
use std::sync::Arc;
use std::sync::atomic::{AtomicU64, Ordering};

use crate::export::{CustomerId, ExportId, Exporter};

/// Starts exports in the background.
#[derive(Debug)]
pub struct Exports {
    exporter: Arc<Exporter>,
    next: AtomicU64,
}

impl Exports {
    pub fn new(exporter: Exporter) -> Self {
        Self {
            exporter: Arc::new(exporter),
            next: AtomicU64::new(1),
        }
    }

    /// Starts an export and returns its id right away.
    pub fn start(&self, customer: CustomerId) -> ExportId {
        let export = ExportId(self.next.fetch_add(1, Ordering::Relaxed));
        let exporter = Arc::clone(&self.exporter);
        tokio::spawn(async move {
            match exporter.run(export, customer).await {
                Ok(pages) => tracing::info!(%export, pages, "export finished"),
                Err(error) => tracing::warn!(%export, %error, "export failed"),
            }
        });
        export
    }
}
RUST

cargo generate-lockfile --offline > /dev/null 2>&1 || true
