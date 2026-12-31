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

mkdir -p src migrations legacy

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

cat > migrations/20250114093012_parcels.sql <<'SQL'
CREATE TABLE parcels (
    id BIGSERIAL PRIMARY KEY,
    code TEXT NOT NULL UNIQUE,
    expires_at TIMESTAMP(3) NOT NULL,
    picked_up_at TIMESTAMP(3),
    created_at TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP
);
SQL

cat > legacy/parcels.repository.ts <<'TS'
import { PrismaClient, Parcel } from '@prisma/client';

export class ParcelsRepository {
    constructor(private readonly prisma: PrismaClient) {}

    async find(id: bigint): Promise<Parcel | null> {
        return this.prisma.parcels.findUnique({ where: { id } });
    }

    /** Parcels nobody picked up in time, the oldest deadline first. */
    async expired(now: Date): Promise<Parcel[]> {
        return this.prisma.parcels.findMany({
            where: { pickedUpAt: null, expiresAt: { lt: now } },
            orderBy: { expiresAt: 'asc' },
        });
    }

    /** False when the parcel is not there or was picked up before. */
    async markPickedUp(id: bigint, at: Date): Promise<boolean> {
        const { count } = await this.prisma.parcels.updateMany({
            where: { id, pickedUpAt: null },
            data: { pickedUpAt: at },
        });
        return count > 0;
    }
}
TS

cat > src/lib.rs <<'RUST'
//! Backend of the parcel lockers.

pub mod parcel;
pub mod repository;
RUST

cat > src/parcel.rs <<'RUST'
//! A parcel in a locker.

use chrono::{DateTime, Utc};

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct ParcelId(pub i64);

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Parcel {
    pub id: ParcelId,
    pub code: String,
    pub expires_at: DateTime<Utc>,
    pub picked_up_at: Option<DateTime<Utc>>,
}
RUST

cat > src/repository.rs <<'RUST'
//! Parcels in PostgreSQL.

use chrono::{DateTime, Utc};
use sqlx::PgPool;

use crate::parcel::{Parcel, ParcelId};

pub struct Parcels {
    pool: PgPool,
}

impl Parcels {
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }

    pub async fn find(
        &self,
        id: ParcelId,
    ) -> Result<Option<Parcel>, sqlx::Error> {
        todo!()
    }

    /// Parcels nobody picked up in time, the oldest deadline first.
    pub async fn expired(
        &self,
        now: DateTime<Utc>,
    ) -> Result<Vec<Parcel>, sqlx::Error> {
        todo!()
    }

    /// False when the parcel is not there or was picked up before.
    pub async fn mark_picked_up(
        &self,
        id: ParcelId,
        at: DateTime<Utc>,
    ) -> Result<bool, sqlx::Error> {
        todo!()
    }
}
RUST
