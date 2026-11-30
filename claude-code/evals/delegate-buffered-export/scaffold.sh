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
cat > src/lib.rs <<'RUST'
//! Export of transfers to CSV.

use std::error::Error;
use std::fmt::{self, Display, Formatter};
use std::io;
use std::path::Path;

/// One transfer of the export.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Transfer {
    /// Identifier of the transfer.
    pub id: u64,
    /// Account the money leaves.
    pub from_account: String,
    /// Account the money arrives at.
    pub to_account: String,
    /// Amount in cents.
    pub amount_cents: u64,
}

/// The export could not be written.
#[derive(Debug)]
pub struct ExportError(io::Error);

impl Display for ExportError {
    fn fmt(&self, formatter: &mut Formatter<'_>) -> fmt::Result {
        write!(formatter, "failed to write the export")
    }
}

impl Error for ExportError {
    fn source(&self) -> Option<&(dyn Error + 'static)> {
        Some(&self.0)
    }
}

impl From<io::Error> for ExportError {
    fn from(error: io::Error) -> Self {
        Self(error)
    }
}

/// Writes `transfers` as CSV to a new file at `path`.
///
/// # Errors
///
/// Returns [`ExportError`] when the file cannot be created or written.
pub fn export_csv(path: &Path, transfers: &[Transfer]) -> Result<(), ExportError> {
    todo!()
}
RUST
