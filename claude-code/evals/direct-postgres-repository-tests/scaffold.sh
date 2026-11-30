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

mkdir -p src migrations .github/workflows

cat > Cargo.toml <<'TOML'
[package]
name = "accounts"
version = "0.1.0"
edition = "2024"
publish = false

[dependencies]
sqlx = { version = "0.8.6", default-features = false, features = ["postgres", "runtime-tokio", "migrate"] }
tokio = { version = "1.54", features = ["macros", "rt-multi-thread"] }
TOML

cat > migrations/20261101000000_users.sql <<'SQL'
CREATE TABLE users (
    id BIGSERIAL PRIMARY KEY,
    email TEXT NOT NULL UNIQUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
SQL

cat > src/lib.rs <<'RUST'
//! Accounts service: user storage in PostgreSQL.

use std::fmt;

use sqlx::PgPool;

/// PostgreSQL error code for a unique constraint violation.
const UNIQUE_VIOLATION: &str = "23505";

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct UserId(pub i64);

#[derive(Debug)]
pub enum RepoError {
    EmailTaken,
    Database(sqlx::Error),
}

impl fmt::Display for RepoError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::EmailTaken => f.write_str("email is already registered"),
            Self::Database(_) => f.write_str("database request failed"),
        }
    }
}

impl std::error::Error for RepoError {
    fn source(&self) -> Option<&(dyn std::error::Error + 'static)> {
        match self {
            Self::EmailTaken => None,
            Self::Database(error) => Some(error),
        }
    }
}

pub struct UserRepository {
    pool: PgPool,
}

impl UserRepository {
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }

    /// Registers a new user; an email that is already taken is rejected.
    pub async fn register(&self, email: &str) -> Result<UserId, RepoError> {
        sqlx::query_scalar::<_, i64>("INSERT INTO users (email) VALUES ($1) RETURNING id")
            .bind(email)
            .fetch_one(&self.pool)
            .await
            .map(UserId)
            .map_err(|error| match &error {
                sqlx::Error::Database(db) if db.code().as_deref() == Some(UNIQUE_VIOLATION) => {
                    RepoError::EmailTaken
                }
                _ => RepoError::Database(error),
            })
    }

    pub async fn find_by_email(&self, email: &str) -> Result<Option<UserId>, RepoError> {
        sqlx::query_scalar::<_, i64>("SELECT id FROM users WHERE email = $1")
            .bind(email)
            .fetch_optional(&self.pool)
            .await
            .map(|id| id.map(UserId))
            .map_err(RepoError::Database)
    }
}
RUST

cat > .github/workflows/ci.yml <<'YAML'
name: ci

on:
  push:
    branches: [main]
  pull_request:

jobs:
  check:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: dtolnay/rust-toolchain@1.100.0
        with:
          components: rustfmt, clippy
      - run: cargo fmt --all --check
      - run: cargo clippy --all-targets --locked -- -D warnings
      - run: cargo test --locked
YAML

cargo generate-lockfile --offline > /dev/null 2>&1 || true
