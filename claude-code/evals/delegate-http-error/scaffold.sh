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
axum = "0.8"
serde_json = "1"
sqlx = { version = "0.8", default-features = false, features = ["postgres", "runtime-tokio"] }
thiserror = "2"
tracing = "0.1"
TOML
cat > src/lib.rs <<'RUST'
//! A blog backend.

pub mod error;
pub mod http;
RUST
cat > src/error.rs <<'RUST'
//! Errors of the application layer.

/// Why a request could not be served.
#[derive(Debug, thiserror::Error)]
pub enum AppError {
    /// The requested post does not exist.
    #[error("post {0} not found")]
    PostNotFound(i64),
    /// Another user already registered this email.
    #[error("email is already taken")]
    EmailTaken,
    /// The request body is invalid.
    #[error("invalid request: {0}")]
    InvalidRequest(String),
    /// The database failed.
    #[error("database error: {0}")]
    Database(#[from] sqlx::Error),
    /// Signing the access token failed.
    #[error("token signing failed: {0}")]
    TokenSigning(String),
}
RUST
cat > src/http.rs <<'RUST'
//! HTTP transport.

use crate::error::AppError;
RUST
