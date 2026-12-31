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

mkdir -p src docs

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

init=prisma/migrations/20250114093012_init
expiry=prisma/migrations/20250302101544_add_expiry
index=prisma/migrations/20250611120230_index_status
mkdir -p "$init" "$expiry" "$index"

cat > "$init/migration.sql" <<'SQL'
-- CreateTable
CREATE TABLE "lockers" (
    "id" BIGSERIAL NOT NULL,
    "address" TEXT NOT NULL,

    CONSTRAINT "lockers_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "parcels" (
    "id" BIGSERIAL NOT NULL,
    "locker_id" BIGINT NOT NULL,
    "code" TEXT NOT NULL,
    "status" TEXT NOT NULL DEFAULT 'STORED',

    CONSTRAINT "parcels_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "parcels_code_key" ON "parcels"("code");

-- AddForeignKey
ALTER TABLE "parcels" ADD CONSTRAINT "parcels_locker_id_fkey" FOREIGN KEY ("locker_id") REFERENCES "lockers"("id") ON DELETE CASCADE ON UPDATE CASCADE;
SQL

cat > "$expiry/migration.sql" <<'SQL'
-- AlterTable
ALTER TABLE "parcels" ADD COLUMN "expires_at" TIMESTAMP(3);
SQL

cat > "$index/migration.sql" <<'SQL'
-- CreateIndex
CREATE INDEX "parcels_status_idx" ON "parcels"("status");
SQL

echo 'provider = "postgresql"' > prisma/migrations/migration_lock.toml

cat > docs/RELEASE.md <<'MD'
# Release

This service replaces the TypeScript backend of the parcel lockers. On the
release day we stop the old container and start this one with the same
`DATABASE_URL`: lockers and parcels stay where they are.

The old backend ran `prisma migrate deploy` at every start. The service
does the same on its own: whoever starts the container runs no commands by
hand. CI and developers start it with an empty database.
MD

cat > src/main.rs <<'RUST'
//! Backend of the parcel lockers.

mod database;

#[tokio::main]
async fn main() -> Result<(), Box<dyn std::error::Error>> {
    let url = std::env::var("DATABASE_URL")?;
    let _pool = database::connect(&url).await?;
    Ok(())
}
RUST

cat > src/database.rs <<'RUST'
//! Connection to PostgreSQL.

use sqlx::PgPool;

/// Opens the pool and brings the schema up to date.
pub async fn connect(url: &str) -> Result<PgPool, ConnectError> {
    todo!()
}
RUST
