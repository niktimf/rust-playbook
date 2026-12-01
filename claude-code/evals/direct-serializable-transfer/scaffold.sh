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
name = "ledger"
version = "0.1.0"
edition = "2024"
publish = false

[dependencies]
sqlx = { version = "0.8.6", default-features = false, features = ["postgres", "runtime-tokio", "migrate"] }
thiserror = "2"
tokio = { version = "1.54", features = ["macros", "rt-multi-thread"] }
TOML

cat > migrations/20261101000000_accounts.sql <<'SQL'
CREATE TABLE accounts (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    balance_cents BIGINT NOT NULL CHECK (balance_cents >= 0)
);

CREATE TABLE transfers (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    from_account BIGINT NOT NULL REFERENCES accounts (id),
    to_account BIGINT NOT NULL REFERENCES accounts (id),
    amount_cents BIGINT NOT NULL CHECK (amount_cents > 0),
    made_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
SQL

cat > docs/DATABASE.md <<'MD'
# Database rules

Every transaction that reads or changes balances runs at the
`SERIALIZABLE` isolation level. Balances are never cached outside the
database.
MD

cat > src/lib.rs <<'RUST'
//! Ledger of customer accounts in PostgreSQL.

pub mod transfer;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct AccountId(pub i64);
RUST

cat > src/transfer.rs <<'RUST'
//! Transfers between accounts.

use sqlx::PgPool;

use crate::AccountId;

pub async fn transfer(
    pool: &PgPool,
    from: AccountId,
    to: AccountId,
    amount_cents: i64,
) -> Result<(), TransferError> {
    todo!()
}
RUST
