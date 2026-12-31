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

cat > migrations/20250114093012_provider_invoices.sql <<'SQL'
CREATE TABLE provider_invoices (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    provider_id BIGINT NOT NULL,
    amount DOUBLE PRECISION NOT NULL,
    billed_at TIMESTAMPTZ NOT NULL
);

CREATE INDEX provider_invoices_provider_id_billed_at_idx
    ON provider_invoices (provider_id, billed_at);
SQL

cat > legacy/invoices.repository.ts <<'TS'
import { PrismaClient } from '@prisma/client';

export class InvoicesRepository {
    constructor(private readonly prisma: PrismaClient) {}

    /** `amount` is in euros, for example 12.34. */
    async add(providerId: bigint, amount: number, billedAt: Date): Promise<void> {
        await this.prisma.providerInvoices.create({
            data: { providerId, amount, billedAt },
        });
    }

    /** Sum of the invoices of a provider, `from` included, `to` excluded. */
    async total(providerId: bigint, from: Date, to: Date): Promise<number> {
        const { _sum } = await this.prisma.providerInvoices.aggregate({
            _sum: { amount: true },
            where: { providerId, billedAt: { gte: from, lt: to } },
        });
        return _sum.amount ?? 0;
    }
}
TS

cat > src/lib.rs <<'RUST'
//! Backend of the parcel lockers.

pub mod invoices;
RUST

cat > src/invoices.rs <<'RUST'
//! Invoices of the hosting providers in PostgreSQL.

use sqlx::PgPool;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct ProviderId(pub i64);

pub struct Invoices {
    pool: PgPool,
}

impl Invoices {
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}
RUST
