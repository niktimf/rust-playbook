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

mkdir -p src migrations docs

cat > Cargo.toml <<'TOML'
[package]
name = "lockers"
version = "0.1.0"
edition = "2024"
publish = false

[dependencies]
chrono = "0.4"
sqlx = { version = "0.9.1", default-features = false, features = ["postgres", "runtime-tokio", "migrate", "macros", "chrono"] }
thiserror = "2"
tokio = { version = "1.54", features = ["macros", "rt-multi-thread"] }
TOML

cat > migrations/20250114093012_init.sql <<'SQL'
CREATE TABLE couriers (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name TEXT NOT NULL
);

CREATE TABLE parcels (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    code TEXT NOT NULL UNIQUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE locker_events (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    parcel_id BIGINT NOT NULL REFERENCES parcels (id) ON DELETE CASCADE,
    payload JSONB NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
SQL

cat > docs/DATABASE.md <<'MD'
# Database

PostgreSQL 18, one server. Sizes in production:

- `couriers`: 900 rows;
- `parcels`: 12 million rows;
- `locker_events`: 200 million rows, every opened door adds one.

The service applies `migrations/` at start.
MD

cat > src/lib.rs <<'RUST'
//! Backend of the parcel lockers.

pub mod repository;
RUST

cat > src/repository.rs <<'RUST'
//! Parcels and damage reports in PostgreSQL.

use sqlx::PgPool;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct ParcelId(pub i64);

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct CourierId(pub i64);

pub struct Repository {
    pool: PgPool,
}

impl Repository {
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}
RUST
