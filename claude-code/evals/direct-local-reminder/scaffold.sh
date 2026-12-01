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

mkdir -p src migrations

cat > Cargo.toml <<'TOML'
[package]
name = "reminders"
version = "0.1.0"
edition = "2024"
publish = false

[dependencies]
chrono = "0.4.45"
sqlx = { version = "0.9.1", default-features = false, features = ["postgres", "runtime-tokio", "migrate", "chrono", "macros"] }
thiserror = "2"
tokio = { version = "1.54", features = ["macros", "rt-multi-thread"] }
uuid = { version = "1.29", features = ["v7"] }
TOML

cat > migrations/20261101000000_users.sql <<'SQL'
CREATE TABLE users (
    id UUID PRIMARY KEY,
    email TEXT NOT NULL UNIQUE
);
SQL

cat > src/lib.rs <<'RUST'
//! Reminders stored in PostgreSQL.

use sqlx::PgPool;
use thiserror::Error;
use uuid::Uuid;

/// Id of a user.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub struct UserId(pub Uuid);

#[derive(Debug, Error)]
pub enum ReminderError {
    #[error("database request failed")]
    Database(#[from] sqlx::Error),
}

pub struct Reminders {
    pool: PgPool,
}

impl Reminders {
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}
RUST

cargo generate-lockfile --offline > /dev/null 2>&1 || true
