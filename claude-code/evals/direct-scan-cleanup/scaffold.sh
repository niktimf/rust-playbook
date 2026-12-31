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

mkdir -p src migrations docs legacy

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

cat > migrations/20250114093012_parcel_scans.sql <<'SQL'
CREATE TABLE parcel_scans (
    locker_id BIGINT NOT NULL,
    parcel_id BIGINT NOT NULL,
    scanned_on DATE NOT NULL DEFAULT CURRENT_DATE,
    scans BIGINT NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (locker_id, scanned_on, parcel_id)
);

CREATE INDEX parcel_scans_parcel_id_scanned_on_idx
    ON parcel_scans (parcel_id, scanned_on);
SQL

cat > docs/SCANS.md <<'MD'
# Parcel scans

Every locker reports how many times each parcel was scanned. A report adds
to the row of the day (`INSERT ... ON CONFLICT DO UPDATE`). Reports come
round the clock, a locker gives up on a report after 5 seconds and the
numbers are lost.

The table gets about 3 million new rows a day. Support looks at the last
14 days, older rows are not needed.

The job runs on Mondays at 00:30.
MD

cat > legacy/cleanup.ts <<'TS'
import { Prisma, PrismaClient } from '@prisma/client';

export class CleanupJob {
    constructor(private readonly prisma: PrismaClient) {}

    async run(): Promise<void> {
        await this.prisma.$executeRaw(Prisma.sql`
            DELETE FROM parcel_scans
            WHERE scanned_on < CURRENT_DATE - INTERVAL '14 days'
        `);
        await this.prisma.$executeRaw(Prisma.sql`VACUUM parcel_scans`);
        await this.prisma.$executeRaw(Prisma.sql`REINDEX TABLE parcel_scans`);
    }
}
TS

cat > src/lib.rs <<'RUST'
//! Backend of the parcel lockers.

pub mod cleanup;
RUST

cat > src/cleanup.rs <<'RUST'
//! Weekly cleanup of parcel scans.

use sqlx::PgPool;

pub async fn clean_old_scans(pool: &PgPool) -> Result<(), sqlx::Error> {
    todo!()
}
RUST
