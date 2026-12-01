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
name = "stays"
version = "0.1.0"
edition = "2024"
publish = false

[dependencies]
chrono = { version = "0.4", default-features = false, features = ["std"] }
sqlx = { version = "0.8.6", default-features = false, features = ["postgres", "runtime-tokio", "migrate", "chrono"] }
thiserror = "2"
tokio = { version = "1.54", features = ["macros", "rt-multi-thread"] }
TOML

cat > migrations/20261101000000_reservations.sql <<'SQL'
CREATE TABLE room_types (
    id BIGSERIAL PRIMARY KEY,
    hotel TEXT NOT NULL,
    name TEXT NOT NULL,
    rooms INTEGER NOT NULL CHECK (rooms > 0)
);

CREATE TABLE reservations (
    id BIGSERIAL PRIMARY KEY,
    room_type_id BIGINT NOT NULL REFERENCES room_types (id),
    night DATE NOT NULL,
    guest_email TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX reservations_by_night ON reservations (room_type_id, night);
SQL

cat > src/lib.rs <<'RUST'
//! Hotel reservations stored in PostgreSQL.

use chrono::NaiveDate;
use sqlx::PgPool;
use thiserror::Error;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct RoomTypeId(pub i64);

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct ReservationId(pub i64);

#[derive(Debug, Error)]
pub enum ReservationError {
    #[error("room type {0:?} does not exist")]
    UnknownRoomType(RoomTypeId),
    #[error("database request failed")]
    Database(#[from] sqlx::Error),
}

pub struct Reservations {
    pool: PgPool,
}

impl Reservations {
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }

    /// Number of rooms of this type in the hotel.
    pub async fn rooms(&self, room_type: RoomTypeId) -> Result<i32, ReservationError> {
        let rooms = sqlx::query_scalar::<_, i32>("SELECT rooms FROM room_types WHERE id = $1")
            .bind(room_type.0)
            .fetch_optional(&self.pool)
            .await?;
        rooms.ok_or(ReservationError::UnknownRoomType(room_type))
    }

    /// Number of reservations of this room type for the night.
    pub async fn reserved(
        &self,
        room_type: RoomTypeId,
        night: NaiveDate,
    ) -> Result<i64, ReservationError> {
        let count = sqlx::query_scalar::<_, i64>(
            "SELECT count(*) FROM reservations WHERE room_type_id = $1 AND night = $2",
        )
        .bind(room_type.0)
        .bind(night)
        .fetch_one(&self.pool)
        .await?;
        Ok(count)
    }
}
RUST

cargo generate-lockfile --offline > /dev/null 2>&1 || true
